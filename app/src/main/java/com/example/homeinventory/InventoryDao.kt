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