$ErrorActionPreference = "Stop"

function Write-ProjectFile {
    param(
        [string]$RelativePath,
        [string]$Content
    )
    $fullPath = Join-Path (Get-Location) $RelativePath
    $dir = Split-Path $fullPath -Parent
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    [System.IO.File]::WriteAllText($fullPath, $Content.TrimStart("`r", "`n"), $utf8NoBom)
    Write-Host "Created: $RelativePath" -ForegroundColor Green
}

Write-ProjectFile ".gitignore" @'
*.iml
.gradle/
/local.properties
/.idea/
.DS_Store
/build/
/app/build/
captures/
.externalNativeBuild/
.cxx/
'@

Write-ProjectFile ".github/workflows/build-apk.yml" @'
name: Build Android APK

on:
  push:
    branches: [ main, master ]
  workflow_dispatch:

jobs:
  build:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Set up JDK 17
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'

      - name: Set up Android SDK
        uses: android-actions/setup-android@v3

      - name: Set up Gradle
        uses: gradle/actions/setup-gradle@v6
        with:
          gradle-version: '8.14.3'

      - name: Build Debug APK
        run: gradle assembleDebug --no-daemon

      - name: Upload Debug APK
        if: success()
        uses: actions/upload-artifact@v4
        with:
          name: home-inventory-debug-apk
          path: app/build/outputs/apk/debug/*.apk
'@

Write-ProjectFile "gradle.properties" @'
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
kotlin.code.style=official
android.nonTransitiveRClass=true
'@

Write-ProjectFile "settings.gradle.kts" @'
pluginManagement {
    repositories {
        google {
            content {
                includeGroupByRegex("com\\.android.*")
                includeGroupByRegex("com\\.google.*")
                includeGroupByRegex("androidx.*")
            }
        }
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "HomeInventory"
include(":app")
'@

Write-ProjectFile "build.gradle.kts" @'
plugins {
    id("com.android.application") version "8.13.2" apply false
    id("org.jetbrains.kotlin.android") version "2.2.0" apply false
    id("org.jetbrains.kotlin.plugin.compose") version "2.2.0" apply false
    id("com.google.devtools.ksp") version "2.2.0-2.0.2" apply false
}
'@

Write-ProjectFile "app/build.gradle.kts" @'
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
    id("com.google.devtools.ksp")
}

android {
    namespace = "com.example.homeinventory"
    compileSdk = 36

    defaultConfig {
        applicationId = "com.example.homeinventory"
        minSdk = 26
        targetSdk = 36
        versionCode = 1
        versionName = "1.0.0"

        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    buildFeatures {
        compose = true
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.activity:activity-compose:1.13.1")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.11.1")
    implementation("androidx.lifecycle:lifecycle-runtime-compose:2.11.1")
    implementation("androidx.lifecycle:lifecycle-viewmodel-compose:2.11.1")

    val composeBom = platform("androidx.compose:compose-bom:2026.09.00")
    implementation(composeBom)
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-graphics")
    implementation("androidx.compose.ui:ui-tooling-preview")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-extended")
    debugImplementation("androidx.compose.ui:ui-tooling")

    val roomVersion = "2.8.5"
    implementation("androidx.room:room-runtime:$roomVersion")
    implementation("androidx.room:room-ktx:$roomVersion")
    ksp("androidx.room:room-compiler:$roomVersion")

    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2")
}
'@

Write-ProjectFile "app/proguard-rules.pro" @'
# Keep Room entities & generated classes intact if minifyEnabled is true
-keep class * extends androidx.room.RoomDatabase
-keep @androidx.room.Entity class *
-dontwarn androidx.room.**
'@

Write-ProjectFile "app/src/main/AndroidManifest.xml" @'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <application
        android:allowBackup="true"
        android:icon="@drawable/ic_launcher"
        android:label="Home Inventory"
        android:roundIcon="@drawable/ic_launcher"
        android:supportsRtl="true"
        android:theme="@android:style/Theme.Material.Light.NoActionBar">

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:windowSoftInputMode="adjustResize">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <provider
            android:name="androidx.core.content.FileProvider"
            android:authorities="${applicationId}.fileprovider"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/file_paths" />
        </provider>

    </application>

</manifest>
'@

Write-ProjectFile "app/src/main/res/drawable/ic_launcher.xml" @'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:fillColor="#4F46E5"
        android:pathData="M0,0h24v24h-24z" />
    <path
        android:fillColor="#FFFFFF"
        android:pathData="M10,20v-6h4v6h5v-8h3L12,3 2,12h3v8z" />
</vector>
'@

Write-ProjectFile "app/src/main/res/xml/file_paths.xml" @'
<?xml version="1.0" encoding="utf-8"?>
<paths>
    <cache-path
        name="camera_cache"
        path="camera/" />
</paths>
'@

Write-ProjectFile "app/src/main/java/com/example/homeinventory/InventoryItem.kt" @'
package com.example.homeinventory

import androidx.room.Entity
import androidx.room.PrimaryKey

object InventoryCategory {
    const val ALL = "All"
    const val DOCUMENTS = "Documents"
    const val ELECTRONICS = "Electronics"
    const val TOOLS = "Tools"
    const val KITCHEN = "Kitchen"
    const val MISC = "Misc"

    val filterPresets = listOf(ALL, DOCUMENTS, ELECTRONICS, TOOLS, KITCHEN, MISC)
    val itemPresets = listOf(DOCUMENTS, ELECTRONICS, TOOLS, KITCHEN, MISC)
}

@Entity(tableName = "inventory_items")
data class InventoryItem(
    @PrimaryKey(autoGenerate = true)
    val id: Int = 0,
    val name: String,
    val location: String,
    val category: String = InventoryCategory.MISC,
    val quantity: Int = 1,
    val isLowStock: Boolean = false,
    val notes: String = "",
    val imagePath: String? = null,
    val updatedAt: Long = System.currentTimeMillis()
)
'@

Write-ProjectFile "app/src/main/java/com/example/homeinventory/InventoryDao.kt" @'
package com.example.homeinventory

import androidx.room.Dao
import androidx.room.Delete
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Transaction
import kotlinx.coroutines.flow.Flow

@Dao
interface InventoryDao {

    @Query("SELECT * FROM inventory_items ORDER BY updatedAt DESC")
    fun observeAllItems(): Flow<List<InventoryItem>>

    @Query("SELECT * FROM inventory_items ORDER BY id ASC")
    suspend fun getAllItemsSnapshot(): List<InventoryItem>

    @Query("SELECT DISTINCT TRIM(location) FROM inventory_items WHERE TRIM(location) != '' ORDER BY location COLLATE NOCASE ASC")
    fun observeDistinctLocations(): Flow<List<String>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertItem(item: InventoryItem): Long

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertItems(items: List<InventoryItem>)

    @Transaction
    suspend fun replaceFromBackup(items: List<InventoryItem>) {
        upsertItems(items)
    }

    @Query("UPDATE inventory_items SET quantity = :quantity, isLowStock = :isLowStock, updatedAt = :updatedAt WHERE id = :id")
    suspend fun updateQuantity(
        id: Int,
        quantity: Int,
        isLowStock: Boolean,
        updatedAt: Long
    )

    @Delete
    suspend fun deleteItem(item: InventoryItem)
}
'@

Write-ProjectFile "app/src/main/java/com/example/homeinventory/InventoryDatabase.kt" @'
package com.example.homeinventory

import android.content.Context
import androidx.room.Database
import androidx.room.Room
import androidx.room.RoomDatabase

@Database(
    entities = [InventoryItem::class],
    version = 1,
    exportSchema = false
)
abstract class InventoryDatabase : RoomDatabase() {

    abstract fun inventoryDao(): InventoryDao

    companion object {
        @Volatile
        private var INSTANCE: InventoryDatabase? = null

        fun getInstance(context: Context): InventoryDatabase {
            return INSTANCE ?: synchronized(this) {
                val instance = Room.databaseBuilder(
                    context.applicationContext,
                    InventoryDatabase::class.java,
                    "home_inventory.db"
                ).build()
                INSTANCE = instance
                instance
            }
        }
    }
}
'@

Write-ProjectFile "app/src/main/java/com/example/homeinventory/InventoryRepository.kt" @'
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
'@

Write-ProjectFile "app/src/main/java/com/example/homeinventory/BackupManager.kt" @'
package com.example.homeinventory

import android.content.Context
import android.net.Uri
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject

class BackupManager(context: Context) {

    private val appContext = context.applicationContext

    suspend fun exportToJsonUri(uri: Uri, items: List<InventoryItem>): Result<Int> =
        withContext(Dispatchers.IO) {
            runCatching {
                val jsonArray = JSONArray()
                items.forEach { item ->
                    val obj = JSONObject().apply {
                        put("id", item.id)
                        put("name", item.name)
                        put("location", item.location)
                        put("category", item.category)
                        put("quantity", item.quantity)
                        put("isLowStock", item.isLowStock)
                        put("notes", item.notes)
                        put("imagePath", item.imagePath ?: JSONObject.NULL)
                        put("updatedAt", item.updatedAt)
                    }
                    jsonArray.put(obj)
                }

                val root = JSONObject().apply {
                    put("schemaVersion", 1)
                    put("exportedAt", System.currentTimeMillis())
                    put("items", jsonArray)
                }

                appContext.contentResolver.openOutputStream(uri)?.use { outputStream ->
                    outputStream.bufferedWriter(Charsets.UTF_8).use { writer ->
                        writer.write(root.toString(2))
                    }
                } ?: error("Unable to open destination file for writing.")

                items.size
            }
        }

    suspend fun importFromJsonUri(uri: Uri): Result<List<InventoryItem>> =
        withContext(Dispatchers.IO) {
            runCatching {
                val rawJson = appContext.contentResolver.openInputStream(uri)?.use { inputStream ->
                    inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
                } ?: error("Unable to open backup file for reading.")

                val trimmed = rawJson.trim()
                if (trimmed.isEmpty()) error("Backup file is empty.")

                val jsonArray = if (trimmed.startsWith("[")) {
                    JSONArray(trimmed)
                } else {
                    val root = JSONObject(trimmed)
                    root.getJSONArray("items")
                }

                val parsedItems = ArrayList<InventoryItem>(jsonArray.length())
                for (index in 0 until jsonArray.length()) {
                    val obj = jsonArray.getJSONObject(index)
                    val name = obj.optString("name", "").trim()
                    val location = obj.optString("location", "").trim()
                    if (name.isEmpty() || location.isEmpty()) continue

                    val quantity = obj.optInt("quantity", 1).coerceAtLeast(0)
                    val rawImagePath = if (obj.isNull("imagePath")) null else obj.optString("imagePath").takeIf { it.isNotBlank() }

                    parsedItems.add(
                        InventoryItem(
                            id = obj.optInt("id", 0).coerceAtLeast(0),
                            name = name,
                            location = location,
                            category = obj.optString("category", InventoryCategory.MISC)
                                .takeIf { it in InventoryCategory.itemPresets }
                                ?: InventoryCategory.MISC,
                            quantity = quantity,
                            isLowStock = obj.optBoolean("isLowStock", quantity <= 1),
                            notes = obj.optString("notes", ""),
                            imagePath = rawImagePath,
                            updatedAt = obj.optLong("updatedAt", System.currentTimeMillis())
                        )
                    )
                }

                parsedItems
            }
        }
}
'@

Write-ProjectFile "app/src/main/java/com/example/homeinventory/InventoryViewModel.kt" @'
package com.example.homeinventory

import android.net.Uri
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import java.io.File

data class HomeUiState(
    val items: List<InventoryItem> = emptyList(),
    val totalItemCount: Int = 0,
    val searchQuery: String = "",
    val selectedCategory: String = InventoryCategory.ALL,
    val lowStockOnly: Boolean = false
)

class InventoryViewModel(
    private val repository: InventoryRepository,
    private val backupManager: BackupManager
) : ViewModel() {

    private val _searchQuery = MutableStateFlow("")
    private val _selectedCategory = MutableStateFlow(InventoryCategory.ALL)
    private val _lowStockOnly = MutableStateFlow(false)

    private val _editingItem = MutableStateFlow<InventoryItem?>(null)
    val editingItem: StateFlow<InventoryItem?> = _editingItem.asStateFlow()

    private val _isItemSheetVisible = MutableStateFlow(false)
    val isItemSheetVisible: StateFlow<Boolean> = _isItemSheetVisible.asStateFlow()

    private val _isSettingsVisible = MutableStateFlow(false)
    val isSettingsVisible: StateFlow<Boolean> = _isSettingsVisible.asStateFlow()

    private val _statusMessages = MutableSharedFlow<String>(extraBufferCapacity = 4)
    val statusMessages: SharedFlow<String> = _statusMessages.asSharedFlow()

    val distinctLocations: StateFlow<List<String>> = repository.distinctLocations
        .stateIn(
            scope = viewModelScope,
            started = SharingStarted.WhileSubscribed(5_000),
            initialValue = emptyList()
        )

    val homeUiState: StateFlow<HomeUiState> = combine(
        repository.allItems,
        _searchQuery,
        _selectedCategory,
        _lowStockOnly
    ) { allItems, query, category, lowStockOnly ->
        val normalizedQuery = query.trim().lowercase()

        val filtered = allItems.filter { item ->
            val matchesCategory = category == InventoryCategory.ALL ||
                item.category.equals(category, ignoreCase = true)

            val matchesLowStock = !lowStockOnly || (item.isLowStock || item.quantity <= 1)

            val matchesQuery = normalizedQuery.isEmpty() ||
                item.name.lowercase().contains(normalizedQuery) ||
                item.location.lowercase().contains(normalizedQuery) ||
                item.notes.lowercase().contains(normalizedQuery)

            matchesCategory && matchesLowStock && matchesQuery
        }

        HomeUiState(
            items = filtered,
            totalItemCount = allItems.size,
            searchQuery = query,
            selectedCategory = category,
            lowStockOnly = lowStockOnly
        )
    }.stateIn(
        scope = viewModelScope,
        started = SharingStarted.WhileSubscribed(5_000),
        initialValue = HomeUiState()
    )

    fun onSearchQueryChange(query: String) {
        _searchQuery.value = query
    }

    fun onCategorySelected(category: String) {
        _selectedCategory.value = category
    }

    fun onToggleLowStock() {
        _lowStockOnly.value = !_lowStockOnly.value
    }

    fun openAddItemSheet() {
        _editingItem.value = null
        _isItemSheetVisible.value = true
    }

    fun openEditItemSheet(item: InventoryItem) {
        _editingItem.value = item
        _isItemSheetVisible.value = true
    }

    fun closeItemSheet() {
        _isItemSheetVisible.value = false
        _editingItem.value = null
    }

    fun openSettingsSheet() {
        _isSettingsVisible.value = true
    }

    fun closeSettingsSheet() {
        _isSettingsVisible.value = false
    }

    fun incrementQuantity(item: InventoryItem) {
        viewModelScope.launch {
            repository.updateQuantity(item, delta = 1)
        }
    }

    fun decrementQuantity(item: InventoryItem) {
        viewModelScope.launch {
            repository.updateQuantity(item, delta = -1)
        }
    }

    fun saveItem(
        existingItem: InventoryItem?,
        name: String,
        location: String,
        category: String,
        quantity: Int,
        notes: String,
        imagePath: String?
    ) {
        viewModelScope.launch {
            val previousImagePath = existingItem?.imagePath
            val updated = if (existingItem != null) {
                existingItem.copy(
                    name = name,
                    location = location,
                    category = category,
                    quantity = quantity.coerceAtLeast(0),
                    isLowStock = quantity <= 1,
                    notes = notes,
                    imagePath = imagePath
                )
            } else {
                InventoryItem(
                    name = name,
                    location = location,
                    category = category,
                    quantity = quantity.coerceAtLeast(0),
                    isLowStock = quantity <= 1,
                    notes = notes,
                    imagePath = imagePath
                )
            }

            repository.saveItem(updated)

            if (previousImagePath != null && previousImagePath != imagePath) {
                repository.deleteLocalThumbnail(previousImagePath)
            }

            closeItemSheet()
        }
    }

    fun deleteItem(item: InventoryItem) {
        viewModelScope.launch {
            repository.deleteItem(item)
            closeItemSheet()
            _statusMessages.tryEmit("Deleted \"${item.name}\"")
        }
    }

    fun createTempCameraFile(): File = repository.createTempCameraFile()

    suspend fun processPickedPhoto(uri: Uri): String? {
        return repository.compressAndSaveFromUri(uri)
    }

    suspend fun processCapturedPhoto(file: File): String? {
        return repository.compressAndSaveFromFile(file)
    }

    fun discardUnusedThumbnail(path: String?) {
        repository.deleteLocalThumbnail(path)
    }

    fun exportBackup(uri: Uri) {
        viewModelScope.launch {
            val snapshot = repository.getAllItemsSnapshot()
            backupManager.exportToJsonUri(uri, snapshot)
                .onSuccess { count ->
                    _statusMessages.tryEmit("Exported $count items to JSON backup")
                }
                .onFailure { error ->
                    _statusMessages.tryEmit("Export failed: ${error.localizedMessage ?: "Unknown error"}")
                }
        }
    }

    fun importBackup(uri: Uri) {
        viewModelScope.launch {
            backupManager.importFromJsonUri(uri)
                .onSuccess { items ->
                    if (items.isEmpty()) {
                        _statusMessages.tryEmit("No valid items found in backup file")
                    } else {
                        repository.importItems(items)
                        _statusMessages.tryEmit("Imported ${items.size} items from backup")
                    }
                }
                .onFailure { error ->
                    _statusMessages.tryEmit("Import failed: ${error.localizedMessage ?: "Invalid JSON"}")
                }
        }
    }

    class Factory(
        private val repository: InventoryRepository,
        private val backupManager: BackupManager
    ) : ViewModelProvider.Factory {
        @Suppress("UNCHECKED_CAST")
        override fun <T : ViewModel> create(modelClass: Class<T>): T {
            if (modelClass.isAssignableFrom(InventoryViewModel::class.java)) {
                return InventoryViewModel(repository, backupManager) as T
            }
            throw IllegalArgumentException("Unknown ViewModel class: ${modelClass.name}")
        }
    }
}
'@

Write-ProjectFile "app/src/main/java/com/example/homeinventory/HomeScreen.kt" @'
package com.example.homeinventory

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.Inventory2
import androidx.compose.material.icons.rounded.LocationOn
import androidx.compose.material.icons.rounded.Remove
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material.icons.rounded.WarningAmber
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.ElevatedCard
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.produceState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HomeScreen(
    uiState: HomeUiState,
    snackbarHostState: SnackbarHostState,
    onSearchQueryChange: (String) -> Unit,
    onCategorySelected: (String) -> Unit,
    onToggleLowStock: () -> Unit,
    onIncrementQuantity: (InventoryItem) -> Unit,
    onDecrementQuantity: (InventoryItem) -> Unit,
    onItemClick: (InventoryItem) -> Unit,
    onAddClick: () -> Unit,
    onSettingsClick: () -> Unit
) {
    Scaffold(
        snackbarHost = { SnackbarHost(hostState = snackbarHostState) },
        topBar = {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(MaterialTheme.colorScheme.surface)
                    .statusBarsPadding()
                    .padding(top = 12.dp, bottom = 4.dp)
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 16.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    OutlinedTextField(
                        value = uiState.searchQuery,
                        onValueChange = onSearchQueryChange,
                        modifier = Modifier.weight(1f),
                        placeholder = {
                            Text(
                                text = "Search item, room, or note...",
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                        },
                        leadingIcon = {
                            Icon(
                                imageVector = Icons.Rounded.Search,
                                contentDescription = "Search"
                            )
                        },
                        trailingIcon = {
                            if (uiState.searchQuery.isNotEmpty()) {
                                IconButton(onClick = { onSearchQueryChange("") }) {
                                    Icon(
                                        imageVector = Icons.Rounded.Close,
                                        contentDescription = "Clear search"
                                    )
                                }
                            }
                        },
                        singleLine = true,
                        shape = RoundedCornerShape(16.dp),
                        colors = OutlinedTextFieldDefaults.colors(
                            focusedContainerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.45f),
                            unfocusedContainerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.45f)
                        )
                    )

                    Spacer(modifier = Modifier.width(8.dp))

                    IconButton(
                        onClick = onSettingsClick,
                        modifier = Modifier.size(48.dp)
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Settings,
                            contentDescription = "Settings and Offline Backup"
                        )
                    }
                }

                Spacer(modifier = Modifier.height(8.dp))

                LazyRow(
                    contentPadding = PaddingValues(horizontal = 16.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    items(InventoryCategory.filterPresets) { category ->
                        FilterChip(
                            selected = uiState.selectedCategory == category,
                            onClick = { onCategorySelected(category) },
                            label = { Text(text = category) }
                        )
                    }

                    item(key = "low_stock_chip") {
                        FilterChip(
                            selected = uiState.lowStockOnly,
                            onClick = onToggleLowStock,
                            label = { Text(text = "Low Stock") },
                            leadingIcon = {
                                Icon(
                                    imageVector = Icons.Rounded.WarningAmber,
                                    contentDescription = null,
                                    modifier = Modifier.size(FilterChipDefaults.IconSize)
                                )
                            },
                            colors = FilterChipDefaults.filterChipColors(
                                selectedContainerColor = MaterialTheme.colorScheme.errorContainer,
                                selectedLabelColor = MaterialTheme.colorScheme.onErrorContainer,
                                selectedLeadingIconColor = MaterialTheme.colorScheme.onErrorContainer
                            )
                        )
                    }
                }
            }
        },
        floatingActionButton = {
            FloatingActionButton(
                onClick = onAddClick,
                containerColor = MaterialTheme.colorScheme.primary,
                contentColor = MaterialTheme.colorScheme.onPrimary
            ) {
                Icon(
                    imageVector = Icons.Rounded.Add,
                    contentDescription = "Add Inventory Item"
                )
            }
        }
    ) { innerPadding ->
        if (uiState.items.isEmpty()) {
            EmptyInventoryState(
                hasAnyItems = uiState.totalItemCount > 0,
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding)
                    .padding(32.dp)
            )
        } else {
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding),
                contentPadding = PaddingValues(
                    start = 16.dp,
                    end = 16.dp,
                    top = 8.dp,
                    bottom = 88.dp
                ),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                items(
                    items = uiState.items,
                    key = { it.id }
                ) { item ->
                    InventoryItemCard(
                        item = item,
                        onDecrement = { onDecrementQuantity(item) },
                        onIncrement = { onIncrementQuantity(item) },
                        onClick = { onItemClick(item) }
                    )
                }
            }
        }
    }
}

@Composable
private fun InventoryItemCard(
    item: InventoryItem,
    onDecrement: () -> Unit,
    onIncrement: () -> Unit,
    onClick: () -> Unit
) {
    ElevatedCard(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick),
        shape = RoundedCornerShape(16.dp),
        elevation = CardDefaults.elevatedCardElevation(defaultElevation = 2.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(12.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            if (!item.imagePath.isNullOrBlank()) {
                LocalThumbnail(
                    imagePath = item.imagePath,
                    size = 52.dp
                )
                Spacer(modifier = Modifier.width(12.dp))
            }

            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Text(
                    text = item.name,
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )

                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Surface(
                        color = MaterialTheme.colorScheme.secondaryContainer,
                        shape = RoundedCornerShape(8.dp)
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 8.dp, vertical = 3.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(3.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.LocationOn,
                                contentDescription = null,
                                modifier = Modifier.size(12.dp),
                                tint = MaterialTheme.colorScheme.onSecondaryContainer
                            )
                            Text(
                                text = item.location,
                                style = MaterialTheme.typography.labelMedium,
                                color = MaterialTheme.colorScheme.onSecondaryContainer,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                        }
                    }

                    if (item.isLowStock || item.quantity <= 1) {
                        Surface(
                            color = MaterialTheme.colorScheme.errorContainer,
                            shape = RoundedCornerShape(8.dp)
                        ) {
                            Text(
                                text = if (item.quantity == 0) "Out" else "Low",
                                style = MaterialTheme.typography.labelSmall,
                                fontWeight = FontWeight.SemiBold,
                                color = MaterialTheme.colorScheme.onErrorContainer,
                                modifier = Modifier.padding(horizontal = 6.dp, vertical = 3.dp)
                            )
                        }
                    }
                }

                if (item.notes.isNotBlank()) {
                    Text(
                        text = item.notes,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }

            Spacer(modifier = Modifier.width(8.dp))

            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                FilledTonalIconButton(
                    onClick = onDecrement,
                    enabled = item.quantity > 0,
                    modifier = Modifier.size(34.dp)
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Remove,
                        contentDescription = "Decrease quantity",
                        modifier = Modifier.size(18.dp)
                    )
                }

                Text(
                    text = item.quantity.toString(),
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.SemiBold,
                    modifier = Modifier.padding(horizontal = 4.dp)
                )

                FilledTonalIconButton(
                    onClick = onIncrement,
                    modifier = Modifier.size(34.dp)
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Add,
                        contentDescription = "Increase quantity",
                        modifier = Modifier.size(18.dp)
                    )
                }
            }
        }
    }
}

@Composable
fun LocalThumbnail(
    imagePath: String,
    size: Dp,
    modifier: Modifier = Modifier
) {
    val bitmap by produceState<Bitmap?>(initialValue = null, key1 = imagePath) {
        value = withContext(Dispatchers.IO) {
            runCatching {
                val file = File(imagePath)
                if (file.exists()) BitmapFactory.decodeFile(file.absolutePath) else null
            }.getOrNull()
        }
    }

    Box(
        modifier = modifier
            .size(size)
            .clip(RoundedCornerShape(10.dp))
            .background(MaterialTheme.colorScheme.surfaceVariant),
        contentAlignment = Alignment.Center
    ) {
        val loadedBitmap = bitmap
        if (loadedBitmap != null) {
            Image(
                bitmap = loadedBitmap.asImageBitmap(),
                contentDescription = "Item thumbnail",
                contentScale = ContentScale.Crop,
                modifier = Modifier.fillMaxSize()
            )
        } else {
            Icon(
                imageVector = Icons.Rounded.Inventory2,
                contentDescription = null,
                tint = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.size(24.dp)
            )
        }
    }
}

@Composable
private fun EmptyInventoryState(
    hasAnyItems: Boolean,
    modifier: Modifier = Modifier
) {
    Column(
        modifier = modifier,
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Icon(
            imageVector = Icons.Rounded.Inventory2,
            contentDescription = null,
            modifier = Modifier.size(64.dp),
            tint = MaterialTheme.colorScheme.primary.copy(alpha = 0.65f)
        )
        Spacer(modifier = Modifier.height(16.dp))
        Text(
            text = if (hasAnyItems) "No matching items" else "Your home inventory is empty",
            style = MaterialTheme.typography.titleMedium,
            fontWeight = FontWeight.SemiBold
        )
        Spacer(modifier = Modifier.height(6.dp))
        Text(
            text = if (hasAnyItems) {
                "Try clearing your search or switching filters."
            } else {
                "Tap the + button below to add your first item."
            },
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
    }
}
'@

Write-ProjectFile "app/src/main/java/com/example/homeinventory/ItemBottomSheet.kt" @'
package com.example.homeinventory

import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material.icons.rounded.PhotoCamera
import androidx.compose.material.icons.rounded.PhotoLibrary
import androidx.compose.material.icons.rounded.Remove
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.SuggestionChip
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import kotlinx.coroutines.launch
import java.io.File

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ItemBottomSheet(
    existingItem: InventoryItem?,
    knownLocations: List<String>,
    onCreateCameraTempFile: () -> File,
    onProcessPickedPhoto: suspend (Uri) -> String?,
    onProcessCapturedPhoto: suspend (File) -> String?,
    onDiscardThumbnail: (String?) -> Unit,
    onSave: (
        existingItem: InventoryItem?,
        name: String,
        location: String,
        category: String,
        quantity: Int,
        notes: String,
        imagePath: String?
    ) -> Unit,
    onDelete: (InventoryItem) -> Unit,
    onDismiss: () -> Unit
) {
    val context = LocalContext.current
    val coroutineScope = rememberCoroutineScope()
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    val nameFocusRequester = remember { FocusRequester() }

    var name by remember(existingItem) { mutableStateOf(existingItem?.name.orEmpty()) }
    var location by remember(existingItem) { mutableStateOf(existingItem?.location.orEmpty()) }
    var category by remember(existingItem) { mutableStateOf(existingItem?.category ?: InventoryCategory.MISC) }
    var quantity by remember(existingItem) { mutableIntStateOf(existingItem?.quantity ?: 1) }
    var notes by remember(existingItem) { mutableStateOf(existingItem?.notes.orEmpty()) }
    var imagePath by remember(existingItem) { mutableStateOf(existingItem?.imagePath) }

    var nameError by remember { mutableStateOf(false) }
    var locationError by remember { mutableStateOf(false) }
    var showDeleteConfirm by remember { mutableStateOf(false) }

    val sessionCreatedThumbnails = remember { mutableStateListOf<String>() }
    var pendingCameraFile by remember { mutableStateOf<File?>(null) }

    val photoPickerLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.PickVisualMedia()
    ) { uri ->
        if (uri != null) {
            coroutineScope.launch {
                val savedPath = onProcessPickedPhoto(uri)
                if (savedPath != null) {
                    sessionCreatedThumbnails.add(savedPath)
                    imagePath = savedPath
                }
            }
        }
    }

    val takePictureLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.TakePicture()
    ) { success ->
        val file = pendingCameraFile
        pendingCameraFile = null
        if (success && file != null) {
            coroutineScope.launch {
                val savedPath = onProcessCapturedPhoto(file)
                if (savedPath != null) {
                    sessionCreatedThumbnails.add(savedPath)
                    imagePath = savedPath
                }
            }
        } else {
            file?.delete()
        }
    }

    LaunchedEffect(Unit) {
        nameFocusRequester.requestFocus()
    }

    val handleDismiss: () -> Unit = {
        sessionCreatedThumbnails.forEach { createdPath ->
            onDiscardThumbnail(createdPath)
        }
        onDismiss()
    }

    ModalBottomSheet(
        onDismissRequest = handleDismiss,
        sheetState = sheetState
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 20.dp)
                .padding(bottom = 24.dp)
                .imePadding(),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Text(
                text = if (existingItem == null) "Add Item" else "Edit Item",
                style = MaterialTheme.typography.headlineSmall,
                fontWeight = FontWeight.Bold
            )

            OutlinedTextField(
                value = name,
                onValueChange = {
                    name = it
                    if (it.isNotBlank()) nameError = false
                },
                label = { Text("Item Name *") },
                placeholder = { Text("e.g., Passport, AA Batteries") },
                isError = nameError,
                supportingText = if (nameError) {
                    { Text("Item name is required") }
                } else null,
                singleLine = true,
                modifier = Modifier
                    .fillMaxWidth()
                    .focusRequester(nameFocusRequester)
            )

            OutlinedTextField(
                value = location,
                onValueChange = {
                    location = it
                    if (it.isNotBlank()) locationError = false
                },
                label = { Text("Location *") },
                placeholder = { Text("e.g., Bedroom Drawer, Kitchen Pantry") },
                isError = locationError,
                supportingText = if (locationError) {
                    { Text("Location is required") }
                } else null,
                singleLine = true,
                modifier = Modifier.fillMaxWidth()
            )

            if (knownLocations.isNotEmpty()) {
                LazyRow(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    contentPadding = PaddingValues(vertical = 2.dp)
                ) {
                    items(knownLocations) { suggestedLocation ->
                        SuggestionChip(
                            onClick = {
                                location = suggestedLocation
                                locationError = false
                            },
                            label = { Text(suggestedLocation) }
                        )
                    }
                }
            }

            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(
                    text = "Category",
                    style = MaterialTheme.typography.labelLarge
                )
                LazyRow(
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    items(InventoryCategory.itemPresets) { preset ->
                        FilterChip(
                            selected = category == preset,
                            onClick = { category = preset },
                            label = { Text(preset) }
                        )
                    }
                }
            }

            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    text = "Quantity",
                    style = MaterialTheme.typography.labelLarge
                )

                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    FilledTonalIconButton(
                        onClick = { if (quantity > 0) quantity -= 1 },
                        enabled = quantity > 0
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Remove,
                            contentDescription = "Decrease quantity"
                        )
                    }

                    Text(
                        text = quantity.toString(),
                        style = MaterialTheme.typography.titleLarge,
                        fontWeight = FontWeight.Bold
                    )

                    FilledTonalIconButton(
                        onClick = { quantity += 1 }
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Add,
                            contentDescription = "Increase quantity"
                        )
                    }
                }
            }

            OutlinedTextField(
                value = notes,
                onValueChange = { notes = it },
                label = { Text("Notes (Optional)") },
                placeholder = { Text("Expiry date, spare parts, etc.") },
                singleLine = true,
                modifier = Modifier.fillMaxWidth()
            )

            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(
                    text = "Photo (Optional)",
                    style = MaterialTheme.typography.labelLarge
                )

                val currentPath = imagePath
                if (!currentPath.isNullOrBlank()) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(12.dp)
                    ) {
                        LocalThumbnail(
                            imagePath = currentPath,
                            size = 64.dp
                        )
                        TextButton(
                            onClick = { imagePath = null }
                        ) {
                            Icon(
                                imageVector = Icons.Rounded.Close,
                                contentDescription = null,
                                modifier = Modifier.size(18.dp)
                            )
                            Spacer(modifier = Modifier.width(4.dp))
                            Text("Remove photo")
                        }
                    }
                }

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    FilledTonalButton(
                        onClick = {
                            val tempFile = onCreateCameraTempFile()
                            pendingCameraFile = tempFile
                            val uri = FileProvider.getUriForFile(
                                context,
                                "${context.packageName}.fileprovider",
                                tempFile
                            )
                            takePictureLauncher.launch(uri)
                        },
                        modifier = Modifier.weight(1f)
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.PhotoCamera,
                            contentDescription = null,
                            modifier = Modifier.size(18.dp)
                        )
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("Camera")
                    }

                    FilledTonalButton(
                        onClick = {
                            photoPickerLauncher.launch(
                                PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)
                            )
                        },
                        modifier = Modifier.weight(1f)
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.PhotoLibrary,
                            contentDescription = null,
                            modifier = Modifier.size(18.dp)
                        )
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("Gallery")
                    }
                }
            }

            Spacer(modifier = Modifier.height(4.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                if (existingItem != null) {
                    OutlinedButton(
                        onClick = { showDeleteConfirm = true },
                        colors = ButtonDefaults.outlinedButtonColors(
                            contentColor = MaterialTheme.colorScheme.error
                        ),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Delete,
                            contentDescription = "Delete item",
                            modifier = Modifier.size(18.dp)
                        )
                        Spacer(modifier = Modifier.width(4.dp))
                        Text("Delete")
                    }
                }

                Button(
                    onClick = {
                        val trimmedName = name.trim()
                        val trimmedLocation = location.trim()
                        nameError = trimmedName.isEmpty()
                        locationError = trimmedLocation.isEmpty()

                        if (!nameError && !locationError) {
                            sessionCreatedThumbnails
                                .filter { it != imagePath }
                                .forEach { unused -> onDiscardThumbnail(unused) }

                            onSave(
                                existingItem,
                                trimmedName,
                                trimmedLocation,
                                category,
                                quantity,
                                notes.trim(),
                                imagePath
                            )
                        }
                    },
                    modifier = Modifier.weight(1f),
                    shape = RoundedCornerShape(12.dp)
                ) {
                    Text(if (existingItem == null) "Save Item" else "Update Item")
                }
            }
        }
    }

    if (showDeleteConfirm && existingItem != null) {
        AlertDialog(
            onDismissRequest = { showDeleteConfirm = false },
            title = { Text("Delete Item?") },
            text = { Text("Remove \"${existingItem.name}\" permanently from your inventory?") },
            confirmButton = {
                TextButton(
                    onClick = {
                        showDeleteConfirm = false
                        sessionCreatedThumbnails.forEach { onDiscardThumbnail(it) }
                        onDelete(existingItem)
                    },
                    colors = ButtonDefaults.textButtonColors(
                        contentColor = MaterialTheme.colorScheme.error
                    )
                ) {
                    Text("Delete")
                }
            },
            dismissButton = {
                TextButton(onClick = { showDeleteConfirm = false }) {
                    Text("Cancel")
                }
            }
        )
    }
}
'@

Write-ProjectFile "app/src/main/java/com/example/homeinventory/SettingsSheet.kt" @'
package com.example.homeinventory

import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Download
import androidx.compose.material.icons.rounded.Upload
import androidx.compose.material3.Button
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsSheet(
    totalItemCount: Int,
    onExportBackup: (Uri) -> Unit,
    onImportBackup: (Uri) -> Unit,
    onDismiss: () -> Unit
) {
    val exportLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.CreateDocument("application/json")
    ) { uri ->
        if (uri != null) {
            onExportBackup(uri)
            onDismiss()
        }
    }

    val importLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            onImportBackup(uri)
            onDismiss()
        }
    }

    ModalBottomSheet(onDismissRequest = onDismiss) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 20.dp)
                .padding(bottom = 28.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            Text(
                text = "Settings & Offline Backup",
                style = MaterialTheme.typography.headlineSmall,
                fontWeight = FontWeight.Bold
            )

            Surface(
                color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.6f),
                shape = RoundedCornerShape(14.dp),
                modifier = Modifier.fillMaxWidth()
            ) {
                Column(
                    modifier = Modifier.padding(14.dp),
                    verticalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    Text(
                        text = "100% Local & Offline",
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.SemiBold
                    )
                    Text(
                        text = "$totalItemCount items stored privately on this device. Zero cloud sync or internet access.",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }

            Button(
                onClick = {
                    val dateStamp = SimpleDateFormat("yyyyMMdd_HHmm", Locale.US).format(Date())
                    exportLauncher.launch("home_inventory_$dateStamp.json")
                },
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(12.dp)
            ) {
                Icon(
                    imageVector = Icons.Rounded.Upload,
                    contentDescription = null,
                    modifier = Modifier.size(18.dp)
                )
                Spacer(modifier = Modifier.width(8.dp))
                Text("Export JSON Backup")
            }

            FilledTonalButton(
                onClick = {
                    importLauncher.launch(
                        arrayOf("application/json", "text/plain", "application/octet-stream")
                    )
                },
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(12.dp)
            ) {
                Icon(
                    imageVector = Icons.Rounded.Download,
                    contentDescription = null,
                    modifier = Modifier.size(18.dp)
                )
                Spacer(modifier = Modifier.width(8.dp))
                Text("Import JSON Backup")
            }

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.End,
                verticalAlignment = Alignment.CenterVertically
            ) {
                TextButton(onClick = onDismiss) {
                    Text("Close")
                }
            }

            Spacer(modifier = Modifier.height(4.dp))
        }
    }
}
'@

Write-ProjectFile "app/src/main/java/com/example/homeinventory/MainActivity.kt" @'
package com.example.homeinventory

import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.dynamicDarkColorScheme
import androidx.compose.material3.dynamicLightColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalContext
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel

class MainActivity : ComponentActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()

        val database = InventoryDatabase.getInstance(applicationContext)
        val repository = InventoryRepository(database.inventoryDao(), applicationContext)
        val backupManager = BackupManager(applicationContext)
        val viewModelFactory = InventoryViewModel.Factory(repository, backupManager)

        setContent {
            HomeInventoryTheme {
                val viewModel: InventoryViewModel = viewModel(factory = viewModelFactory)
                val uiState by viewModel.homeUiState.collectAsStateWithLifecycle()
                val distinctLocations by viewModel.distinctLocations.collectAsStateWithLifecycle()
                val editingItem by viewModel.editingItem.collectAsStateWithLifecycle()
                val isItemSheetVisible by viewModel.isItemSheetVisible.collectAsStateWithLifecycle()
                val isSettingsVisible by viewModel.isSettingsVisible.collectAsStateWithLifecycle()

                val snackbarHostState = remember { SnackbarHostState() }

                LaunchedEffect(viewModel) {
                    viewModel.statusMessages.collect { message ->
                        snackbarHostState.showSnackbar(message)
                    }
                }

                HomeScreen(
                    uiState = uiState,
                    snackbarHostState = snackbarHostState,
                    onSearchQueryChange = viewModel::onSearchQueryChange,
                    onCategorySelected = viewModel::onCategorySelected,
                    onToggleLowStock = viewModel::onToggleLowStock,
                    onIncrementQuantity = viewModel::incrementQuantity,
                    onDecrementQuantity = viewModel::decrementQuantity,
                    onItemClick = viewModel::openEditItemSheet,
                    onAddClick = viewModel::openAddItemSheet,
                    onSettingsClick = viewModel::openSettingsSheet
                )

                if (isItemSheetVisible) {
                    ItemBottomSheet(
                        existingItem = editingItem,
                        knownLocations = distinctLocations,
                        onCreateCameraTempFile = viewModel::createTempCameraFile,
                        onProcessPickedPhoto = viewModel::processPickedPhoto,
                        onProcessCapturedPhoto = viewModel::processCapturedPhoto,
                        onDiscardThumbnail = viewModel::discardUnusedThumbnail,
                        onSave = viewModel::saveItem,
                        onDelete = viewModel::deleteItem,
                        onDismiss = viewModel::closeItemSheet
                    )
                }

                if (isSettingsVisible) {
                    SettingsSheet(
                        totalItemCount = uiState.totalItemCount,
                        onExportBackup = viewModel::exportBackup,
                        onImportBackup = viewModel::importBackup,
                        onDismiss = viewModel::closeSettingsSheet
                    )
                }
            }
        }
    }
}

@Composable
fun HomeInventoryTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit
) {
    val context = LocalContext.current
    val colorScheme = when {
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
            if (darkTheme) dynamicDarkColorScheme(context) else dynamicLightColorScheme(context)
        }
        darkTheme -> darkColorScheme()
        else -> lightColorScheme()
    }

    MaterialTheme(
        colorScheme = colorScheme,
        content = content
    )
}
'@

Write-Host "`nAll 18 files generated cleanly! Push to GitHub and check the Actions tab for your APK." -ForegroundColor Cyan