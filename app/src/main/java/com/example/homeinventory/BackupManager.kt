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