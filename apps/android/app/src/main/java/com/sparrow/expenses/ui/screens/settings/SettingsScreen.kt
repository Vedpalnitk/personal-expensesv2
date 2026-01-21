package com.sparrow.expenses.ui.screens.settings

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Logout
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.dp
import com.sparrow.expenses.ui.components.GlassCard
import com.sparrow.expenses.ui.components.GradientBackground
import com.sparrow.expenses.ui.theme.*

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsScreen(
    onLogout: () -> Unit,
    onNavigateToGoals: () -> Unit,
    onNavigateToMoneyFlow: () -> Unit
) {
    var showLogoutDialog by remember { mutableStateOf(false) }

    if (showLogoutDialog) {
        AlertDialog(
            onDismissRequest = { showLogoutDialog = false },
            title = { Text("Sign Out") },
            text = { Text("Are you sure you want to sign out?") },
            confirmButton = {
                TextButton(onClick = {
                    showLogoutDialog = false
                    onLogout()
                }) {
                    Text("Sign Out", color = StatusNegative)
                }
            },
            dismissButton = {
                TextButton(onClick = { showLogoutDialog = false }) {
                    Text("Cancel")
                }
            },
            containerColor = DarkBackground3,
            titleContentColor = ForegroundLight,
            textContentColor = ForegroundDark
        )
    }

    GradientBackground {
        Scaffold(
            containerColor = androidx.compose.ui.graphics.Color.Transparent,
            topBar = {
                TopAppBar(
                    title = {
                        Text(
                            "More",
                            style = MaterialTheme.typography.headlineMedium,
                            color = ForegroundLight
                        )
                    },
                    colors = TopAppBarDefaults.topAppBarColors(
                        containerColor = androidx.compose.ui.graphics.Color.Transparent
                    )
                )
            }
        ) { paddingValues ->
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(paddingValues)
                    .padding(horizontal = Spacing.md),
                verticalArrangement = Arrangement.spacedBy(Spacing.sm),
                contentPadding = PaddingValues(vertical = Spacing.md)
            ) {
                // Quick Access Section
                item {
                    Text(
                        text = "Quick Access",
                        style = MaterialTheme.typography.labelMedium,
                        color = MutedDark,
                        modifier = Modifier.padding(bottom = Spacing.xs)
                    )
                }

                item {
                    GlassCard(modifier = Modifier.fillMaxWidth()) {
                        Column {
                            SettingsItem(
                                icon = Icons.Default.Flag,
                                title = "Goals",
                                subtitle = "Track your savings goals",
                                onClick = onNavigateToGoals
                            )
                            HorizontalDivider(color = GlassBorderDark)
                            SettingsItem(
                                icon = Icons.Default.SwapHoriz,
                                title = "Money Flow",
                                subtitle = "View all transactions",
                                onClick = onNavigateToMoneyFlow
                            )
                        }
                    }
                }

                // Preferences Section
                item {
                    Spacer(modifier = Modifier.height(Spacing.md))
                    Text(
                        text = "Preferences",
                        style = MaterialTheme.typography.labelMedium,
                        color = MutedDark,
                        modifier = Modifier.padding(bottom = Spacing.xs)
                    )
                }

                item {
                    GlassCard(modifier = Modifier.fillMaxWidth()) {
                        Column {
                            SettingsItem(
                                icon = Icons.Default.Palette,
                                title = "Appearance",
                                subtitle = "Dark theme",
                                onClick = { }
                            )
                            HorizontalDivider(color = GlassBorderDark)
                            SettingsItem(
                                icon = Icons.Default.Notifications,
                                title = "Notifications",
                                subtitle = "Manage alerts",
                                onClick = { }
                            )
                            HorizontalDivider(color = GlassBorderDark)
                            SettingsItem(
                                icon = Icons.Default.AttachMoney,
                                title = "Currency",
                                subtitle = "Default currency settings",
                                onClick = { }
                            )
                        }
                    }
                }

                // App Section
                item {
                    Spacer(modifier = Modifier.height(Spacing.md))
                    Text(
                        text = "App",
                        style = MaterialTheme.typography.labelMedium,
                        color = MutedDark,
                        modifier = Modifier.padding(bottom = Spacing.xs)
                    )
                }

                item {
                    GlassCard(modifier = Modifier.fillMaxWidth()) {
                        Column {
                            SettingsItem(
                                icon = Icons.Default.Info,
                                title = "About",
                                subtitle = "Version 1.0.0",
                                onClick = { }
                            )
                            HorizontalDivider(color = GlassBorderDark)
                            SettingsItem(
                                icon = Icons.Default.Policy,
                                title = "Privacy Policy",
                                subtitle = "View our privacy policy",
                                onClick = { }
                            )
                            HorizontalDivider(color = GlassBorderDark)
                            SettingsItem(
                                icon = Icons.Default.Description,
                                title = "Terms of Service",
                                subtitle = "View terms and conditions",
                                onClick = { }
                            )
                        }
                    }
                }

                // Account Section
                item {
                    Spacer(modifier = Modifier.height(Spacing.md))
                    Text(
                        text = "Account",
                        style = MaterialTheme.typography.labelMedium,
                        color = MutedDark,
                        modifier = Modifier.padding(bottom = Spacing.xs)
                    )
                }

                item {
                    GlassCard(modifier = Modifier.fillMaxWidth()) {
                        SettingsItem(
                            icon = Icons.AutoMirrored.Filled.Logout,
                            title = "Sign Out",
                            subtitle = "Sign out of your account",
                            onClick = { showLogoutDialog = true },
                            tint = StatusNegative
                        )
                    }
                }

                // Footer
                item {
                    Spacer(modifier = Modifier.height(Spacing.xl))
                    Text(
                        text = "Sparrow Expenses",
                        style = MaterialTheme.typography.bodySmall,
                        color = MutedDark.copy(alpha = 0.5f),
                        modifier = Modifier.fillMaxWidth()
                    )
                    Text(
                        text = "Track your finances with ease",
                        style = MaterialTheme.typography.labelSmall,
                        color = MutedDark.copy(alpha = 0.3f),
                        modifier = Modifier.fillMaxWidth()
                    )
                }
            }
        }
    }
}

@Composable
private fun SettingsItem(
    icon: ImageVector,
    title: String,
    subtitle: String,
    onClick: () -> Unit,
    tint: androidx.compose.ui.graphics.Color = AccentBlue
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick)
            .padding(Spacing.sm),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(Spacing.md)
    ) {
        Icon(
            imageVector = icon,
            contentDescription = null,
            tint = tint,
            modifier = Modifier.size(24.dp)
        )
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = title,
                style = MaterialTheme.typography.bodyMedium,
                color = if (tint == StatusNegative) StatusNegative else ForegroundLight
            )
            Text(
                text = subtitle,
                style = MaterialTheme.typography.labelSmall,
                color = MutedDark
            )
        }
        Icon(
            imageVector = Icons.Default.ChevronRight,
            contentDescription = null,
            tint = MutedDark,
            modifier = Modifier.size(20.dp)
        )
    }
}
