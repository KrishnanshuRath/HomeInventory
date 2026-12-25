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