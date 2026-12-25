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