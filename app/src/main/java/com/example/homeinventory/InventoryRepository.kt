package com.example.homeinventory

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileOutputStream
import java.util.UUID
import kotlin.math.max

class InventoryRepository(
    private val dao: InventoryDao,
    context: Context
) {
    private val appContext = context.applicationContext
    private val thumbnailsDir: File by lazy {
        File(appContext.filesDir, "thumbnails").apply {
            if (!exists()) mkdirs()
        }
    }

    val allItems: Flow<List<InventoryItem>> = dao.observeAllItems()
    val distinctLocations: Flow<List<String>> = dao.observeDistinctLocations()

    suspend fun getAllItemsSnapshot(): List<InventoryItem> = withContext(Dispatchers.IO) {
        dao.getAllItemsSnapshot()
    }

    suspend fun saveItem(item: InventoryItem) = withContext(Dispatchers.IO) {
        val cleanQuantity = item.quantity.coerceAtLeast(0)
        val normalized = item.copy(
            name = item.name.trim(),
            location = item.location.trim(),
            notes = item.notes.trim(),
            quantity = cleanQuantity,
            isLowStock = cleanQuantity <= 1,
            updatedAt = System.currentTimeMillis()
        )
        dao.upsertItem(normalized)
    }

    suspend fun updateQuantity(item: InventoryItem, delta: Int) = withContext(Dispatchers.IO) {
        val newQuantity = (item.quantity + delta).coerceAtLeast(0)
        if (newQuantity == item.quantity) return@withContext
        dao.updateQuantity(
            id = item.id,
            quantity = newQuantity,
            isLowStock = newQuantity <= 1,
            updatedAt = System.currentTimeMillis()
        )
    }

    suspend fun deleteItem(item: InventoryItem) = withContext(Dispatchers.IO) {
        dao.deleteItem(item)
        deleteLocalThumbnail(item.imagePath)
    }

    suspend fun importItems(items: List<InventoryItem>) = withContext(Dispatchers.IO) {
        val sanitized = items.map { item ->
            val cleanQty = item.quantity.coerceAtLeast(0)
            val validImagePath = item.imagePath?.takeIf { File(it).exists() }
            item.copy(
                name = item.name.trim(),
                location = item.location.trim(),
                category = if (item.category in InventoryCategory.itemPresets) item.category else InventoryCategory.MISC,
                quantity = cleanQty,
                isLowStock = item.isLowStock || cleanQty <= 1,
                notes = item.notes.trim(),
                imagePath = validImagePath
            )
        }
        dao.replaceFromBackup(sanitized)
    }

    fun createTempCameraFile(): File {
        val cameraCacheDir = File(appContext.cacheDir, "camera").apply {
            if (!exists()) mkdirs()
        }
        return File(cameraCacheDir, "capture_${UUID.randomUUID()}.jpg")
    }

    suspend fun compressAndSaveFromUri(uri: Uri): String? = withContext(Dispatchers.IO) {
        runCatching {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            appContext.contentResolver.openInputStream(uri)?.use { stream ->
                BitmapFactory.decodeStream(stream, null, bounds)
            }
            if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return@runCatching null

            val decodeOptions = BitmapFactory.Options().apply {
                inSampleSize = calculateInSampleSize(bounds.outWidth, bounds.outHeight, 512, 512)
            }
            val decoded = appContext.contentResolver.openInputStream(uri)?.use { stream ->
                BitmapFactory.decodeStream(stream, null, decodeOptions)
            } ?: return@runCatching null

            val rotation = appContext.contentResolver.openInputStream(uri)?.use { stream ->
                exifRotationDegrees(ExifInterface(stream))
            } ?: 0f

            saveCompressedThumbnail(decoded, rotation)
        }.getOrNull()
    }

    suspend fun compressAndSaveFromFile(sourceFile: File): String? = withContext(Dispatchers.IO) {
        runCatching {
            if (!sourceFile.exists()) return@runCatching null
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(sourceFile.absolutePath, bounds)
            if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return@runCatching null

            val decodeOptions = BitmapFactory.Options().apply {
                inSampleSize = calculateInSampleSize(bounds.outWidth, bounds.outHeight, 512, 512)
            }
            val decoded = BitmapFactory.decodeFile(sourceFile.absolutePath, decodeOptions)
                ?: return@runCatching null

            val rotation = exifRotationDegrees(ExifInterface(sourceFile.absolutePath))
            val savedPath = saveCompressedThumbnail(decoded, rotation)
            sourceFile.delete()
            savedPath
        }.getOrNull()
    }

    fun deleteLocalThumbnail(path: String?) {
        if (path.isNullOrBlank()) return
        runCatching {
            val target = File(path)
            val rootPath = appContext.filesDir.canonicalPath
            if (target.exists() && target.canonicalPath.startsWith(rootPath)) {
                target.delete()
            }
        }
    }

    private fun saveCompressedThumbnail(source: Bitmap, rotationDegrees: Float): String {
        val oriented = if (rotationDegrees != 0f) {
            val matrix = Matrix().apply { postRotate(rotationDegrees) }
            Bitmap.createBitmap(source, 0, 0, source.width, source.height, matrix, true).also {
                if (it !== source) source.recycle()
            }
        } else {
            source
        }

        val maxSide = 256
        val longest = max(oriented.width, oriented.height)
        val finalBitmap = if (longest > maxSide) {
            val scale = maxSide.toFloat() / longest.toFloat()
            val targetW = (oriented.width * scale).toInt().coerceAtLeast(1)
            val targetH = (oriented.height * scale).toInt().coerceAtLeast(1)
            Bitmap.createScaledBitmap(oriented, targetW, targetH, true).also {
                if (it !== oriented) oriented.recycle()
            }
        } else {
            oriented
        }

        val outFile = File(thumbnailsDir, "thumb_${UUID.randomUUID()}.jpg")
        FileOutputStream(outFile).use { out ->
            finalBitmap.compress(Bitmap.CompressFormat.JPEG, 80, out)
        }
        finalBitmap.recycle()
        return outFile.absolutePath
    }

    private fun calculateInSampleSize(width: Int, height: Int, reqWidth: Int, reqHeight: Int): Int {
        var inSampleSize = 1
        if (height > reqHeight || width > reqWidth) {
            val halfHeight = height / 2
            val halfWidth = width / 2
            while (halfHeight / inSampleSize >= reqHeight && halfWidth / inSampleSize >= reqWidth) {
                inSampleSize *= 2
            }
        }
        return inSampleSize
    }

    private fun exifRotationDegrees(exif: ExifInterface): Float {
        return when (exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
            ExifInterface.ORIENTATION_ROTATE_90 -> 90f
            ExifInterface.ORIENTATION_ROTATE_180 -> 180f
            ExifInterface.ORIENTATION_ROTATE_270 -> 270f
            else -> 0f
        }
    }
}