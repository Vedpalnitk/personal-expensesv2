package com.sparrow.expenses.ui.navigation

sealed class Screen(val route: String) {
    data object Splash : Screen("splash")
    data object Login : Screen("login")
    data object Dashboard : Screen("dashboard")
    data object Expenses : Screen("expenses")
    data object AddExpense : Screen("add_expense")
    data object EditExpense : Screen("edit_expense/{expenseId}") {
        fun createRoute(expenseId: String) = "edit_expense/$expenseId"
    }
    data object Income : Screen("income")
    data object AddIncome : Screen("add_income")
    data object Budget : Screen("budget")
    data object Goals : Screen("goals")
    data object AddGoal : Screen("add_goal")
    data object MoneyFlow : Screen("money_flow")
    data object Settings : Screen("settings")
    data object Accounts : Screen("accounts")
}

sealed class BottomNavItem(
    val route: String,
    val title: String,
    val icon: String
) {
    data object Dashboard : BottomNavItem(Screen.Dashboard.route, "Home", "home")
    data object Expenses : BottomNavItem(Screen.Expenses.route, "Expenses", "receipt_long")
    data object Income : BottomNavItem(Screen.Income.route, "Income", "trending_up")
    data object Budget : BottomNavItem(Screen.Budget.route, "Budget", "account_balance_wallet")
    data object More : BottomNavItem("more", "More", "more_horiz")
}
