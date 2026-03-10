package com.sparrow.expenses.ui.navigation

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.AccountBalanceWallet
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.MoreHoriz
import androidx.compose.material.icons.filled.Receipt
import androidx.compose.material.icons.filled.TrendingUp
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.navigation.NavHostController
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import com.sparrow.expenses.ui.screens.auth.AuthViewModel
import com.sparrow.expenses.ui.screens.auth.LoginScreen
import com.sparrow.expenses.ui.screens.budget.BudgetScreen
import com.sparrow.expenses.ui.screens.dashboard.DashboardScreen
import com.sparrow.expenses.ui.screens.expenses.AddExpenseScreen
import com.sparrow.expenses.ui.screens.expenses.ExpensesScreen
import com.sparrow.expenses.ui.screens.goals.AddGoalScreen
import com.sparrow.expenses.ui.screens.goals.GoalsScreen
import com.sparrow.expenses.ui.screens.income.AddIncomeScreen
import com.sparrow.expenses.ui.screens.income.IncomeScreen
import com.sparrow.expenses.ui.screens.moneyflow.MoneyFlowScreen
import com.sparrow.expenses.ui.screens.settings.SettingsScreen
import com.sparrow.expenses.ui.components.GradientBackground
import com.sparrow.expenses.ui.components.LoadingIndicator
import com.sparrow.expenses.ui.theme.AccentBlue
import com.sparrow.expenses.ui.theme.CardBackgroundDark
import com.sparrow.expenses.ui.theme.DarkBackground1
import com.sparrow.expenses.ui.theme.GlassBorderDark
import com.sparrow.expenses.ui.theme.MutedDark
import com.sparrow.expenses.ui.theme.Radius
import com.sparrow.expenses.ui.theme.Spacing

@Composable
fun SparrowNavHost(
    authViewModel: AuthViewModel = hiltViewModel()
) {
    val navController = rememberNavController()
    val authState by authViewModel.authState.collectAsState()

    LaunchedEffect(Unit) {
        authViewModel.checkSession()
    }

    when (authState) {
        is AuthViewModel.AuthState.Loading -> {
            GradientBackground {
                LoadingIndicator()
            }
        }
        is AuthViewModel.AuthState.Unauthenticated -> {
            NavHost(
                navController = navController,
                startDestination = Screen.Login.route
            ) {
                composable(Screen.Login.route) {
                    LoginScreen(
                        onLoginSuccess = {
                            authViewModel.checkSession()
                        }
                    )
                }
            }
        }
        is AuthViewModel.AuthState.Authenticated -> {
            MainNavigator(
                navController = navController,
                onLogout = { authViewModel.logout() }
            )
        }
    }
}

@Composable
private fun MainNavigator(
    navController: NavHostController,
    onLogout: () -> Unit
) {
    val navBackStackEntry by navController.currentBackStackEntryAsState()
    val currentRoute = navBackStackEntry?.destination?.route

    val bottomNavItems = listOf(
        BottomNavData(BottomNavItem.Dashboard.route, "Home", Icons.Default.Home),
        BottomNavData(BottomNavItem.Expenses.route, "Expenses", Icons.Default.Receipt),
        BottomNavData(BottomNavItem.Income.route, "Income", Icons.Default.TrendingUp),
        BottomNavData(BottomNavItem.Budget.route, "Budget", Icons.Default.AccountBalanceWallet),
        BottomNavData("more", "More", Icons.Default.MoreHoriz)
    )

    var showMoreMenu by remember { mutableStateOf(false) }

    val showBottomBar = currentRoute in bottomNavItems.map { it.route } ||
            currentRoute == Screen.Goals.route ||
            currentRoute == Screen.MoneyFlow.route ||
            currentRoute == Screen.Settings.route

    Scaffold(
        containerColor = DarkBackground1,
        bottomBar = {
            if (showBottomBar) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = Spacing.md, vertical = Spacing.s)
                        .shadow(elevation = Spacing.s, shape = RoundedCornerShape(Radius.lg))
                        .clip(RoundedCornerShape(Radius.lg))
                        .background(CardBackgroundDark)
                        .border(
                            width = Spacing.xxs / 2,
                            color = GlassBorderDark,
                            shape = RoundedCornerShape(Radius.lg)
                        )
                ) {
                    NavigationBar(
                        containerColor = androidx.compose.ui.graphics.Color.Transparent
                    ) {
                        bottomNavItems.forEach { item ->
                            val isSelected = when (item.route) {
                                "more" -> currentRoute in listOf(
                                    Screen.Goals.route,
                                    Screen.MoneyFlow.route,
                                    Screen.Settings.route
                                )
                                else -> currentRoute == item.route
                            }

                            NavigationBarItem(
                                icon = { Icon(item.icon, contentDescription = item.title) },
                                label = { Text(item.title) },
                                selected = isSelected,
                                onClick = {
                                    if (item.route == "more") {
                                        showMoreMenu = !showMoreMenu
                                        if (!showMoreMenu) {
                                            navController.navigate(Screen.Settings.route) {
                                                popUpTo(Screen.Dashboard.route)
                                                launchSingleTop = true
                                            }
                                        }
                                    } else {
                                        navController.navigate(item.route) {
                                            popUpTo(Screen.Dashboard.route)
                                            launchSingleTop = true
                                        }
                                    }
                                },
                                colors = NavigationBarItemDefaults.colors(
                                    selectedIconColor = AccentBlue,
                                    selectedTextColor = AccentBlue,
                                    indicatorColor = AccentBlue.copy(alpha = 0.16f),
                                    unselectedIconColor = MutedDark,
                                    unselectedTextColor = MutedDark
                                )
                            )
                        }
                    }
                }
            }
        }
    ) { paddingValues ->
        NavHost(
            navController = navController,
            startDestination = Screen.Dashboard.route,
            modifier = Modifier.padding(paddingValues)
        ) {
            composable(Screen.Dashboard.route) {
                DashboardScreen(
                    onNavigateToExpenses = { navController.navigate(Screen.Expenses.route) },
                    onNavigateToIncome = { navController.navigate(Screen.Income.route) },
                    onNavigateToGoals = { navController.navigate(Screen.Goals.route) }
                )
            }

            composable(Screen.Expenses.route) {
                ExpensesScreen(
                    onAddExpense = { navController.navigate(Screen.AddExpense.route) }
                )
            }

            composable(Screen.AddExpense.route) {
                AddExpenseScreen(
                    onNavigateBack = { navController.popBackStack() }
                )
            }

            composable(Screen.Income.route) {
                IncomeScreen(
                    onAddIncome = { navController.navigate(Screen.AddIncome.route) }
                )
            }

            composable(Screen.AddIncome.route) {
                AddIncomeScreen(
                    onNavigateBack = { navController.popBackStack() }
                )
            }

            composable(Screen.AddGoal.route) {
                AddGoalScreen(
                    onNavigateBack = { navController.popBackStack() }
                )
            }

            composable(Screen.Budget.route) {
                BudgetScreen()
            }

            composable(Screen.Goals.route) {
                GoalsScreen(
                    onAddGoal = { navController.navigate(Screen.AddGoal.route) },
                    onEditGoal = { /* TODO: Add edit goal route */ }
                )
            }

            composable(Screen.MoneyFlow.route) {
                MoneyFlowScreen()
            }

            composable(Screen.Settings.route) {
                SettingsScreen(
                    onLogout = onLogout,
                    onNavigateToGoals = { navController.navigate(Screen.Goals.route) },
                    onNavigateToMoneyFlow = { navController.navigate(Screen.MoneyFlow.route) }
                )
            }
        }
    }
}

private data class BottomNavData(
    val route: String,
    val title: String,
    val icon: ImageVector
)
