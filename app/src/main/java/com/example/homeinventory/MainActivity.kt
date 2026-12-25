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