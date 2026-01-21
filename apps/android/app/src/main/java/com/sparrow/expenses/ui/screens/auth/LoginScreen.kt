package com.sparrow.expenses.ui.screens.auth

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.systemBarsPadding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Snackbar
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import com.sparrow.expenses.ui.components.GlassCard
import com.sparrow.expenses.ui.components.GradientBackground
import com.sparrow.expenses.ui.components.SparrowButton
import com.sparrow.expenses.ui.components.SparrowTextField
import com.sparrow.expenses.ui.theme.ForegroundLight
import com.sparrow.expenses.ui.theme.MutedDark
import com.sparrow.expenses.ui.theme.Spacing
import com.sparrow.expenses.ui.theme.StatusNegative

@Composable
fun LoginScreen(
    onLoginSuccess: () -> Unit,
    viewModel: LoginViewModel = hiltViewModel()
) {
    val uiState by viewModel.uiState.collectAsState()
    val snackbarHostState = remember { SnackbarHostState() }

    LaunchedEffect(uiState.isSuccess) {
        if (uiState.isSuccess) {
            onLoginSuccess()
        }
    }

    LaunchedEffect(uiState.errorMessage) {
        uiState.errorMessage?.let { error ->
            snackbarHostState.showSnackbar(error)
            viewModel.clearError()
        }
    }

    GradientBackground {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .systemBarsPadding()
                .padding(Spacing.lg),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            Spacer(modifier = Modifier.weight(1f))

            Text(
                text = "Sparrow",
                style = MaterialTheme.typography.displayLarge,
                color = ForegroundLight
            )

            Text(
                text = "Expenses",
                style = MaterialTheme.typography.headlineMedium,
                color = MutedDark
            )

            Spacer(modifier = Modifier.height(48.dp))

            GlassCard(
                modifier = Modifier.fillMaxWidth()
            ) {
                Column(
                    modifier = Modifier.fillMaxWidth(),
                    verticalArrangement = Arrangement.spacedBy(Spacing.md)
                ) {
                    Text(
                        text = "Sign In",
                        style = MaterialTheme.typography.headlineSmall,
                        color = ForegroundLight,
                        modifier = Modifier.fillMaxWidth(),
                        textAlign = TextAlign.Center
                    )

                    Spacer(modifier = Modifier.height(Spacing.sm))

                    SparrowTextField(
                        value = uiState.email,
                        onValueChange = viewModel::onEmailChange,
                        label = "Email",
                        placeholder = "Enter your email",
                        keyboardType = KeyboardType.Email,
                        imeAction = ImeAction.Next
                    )

                    SparrowTextField(
                        value = uiState.password,
                        onValueChange = viewModel::onPasswordChange,
                        label = "Password",
                        placeholder = "Enter your password",
                        isPassword = true,
                        imeAction = ImeAction.Done,
                        onImeAction = { viewModel.login() }
                    )

                    Spacer(modifier = Modifier.height(Spacing.sm))

                    SparrowButton(
                        text = "Sign In",
                        onClick = { viewModel.login() },
                        isLoading = uiState.isLoading,
                        enabled = uiState.email.isNotBlank() && uiState.password.isNotBlank()
                    )
                }
            }

            Spacer(modifier = Modifier.weight(1f))

            Text(
                text = "Track your expenses with ease",
                style = MaterialTheme.typography.bodySmall,
                color = MutedDark.copy(alpha = 0.7f)
            )

            Spacer(modifier = Modifier.height(Spacing.md))
        }

        SnackbarHost(
            hostState = snackbarHostState,
            modifier = Modifier
                .align(Alignment.BottomCenter)
                .padding(Spacing.md)
        ) { data ->
            Snackbar(
                snackbarData = data,
                containerColor = StatusNegative,
                contentColor = ForegroundLight
            )
        }
    }
}

@Composable
private fun LoginScreenContent(
    email: String = "",
    password: String = "",
    isLoading: Boolean = false,
    onEmailChange: (String) -> Unit = {},
    onPasswordChange: (String) -> Unit = {},
    onLogin: () -> Unit = {}
) {
    GradientBackground {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .systemBarsPadding()
                .padding(Spacing.lg),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            Spacer(modifier = Modifier.weight(1f))

            Text(
                text = "Sparrow",
                style = MaterialTheme.typography.displayLarge,
                color = ForegroundLight
            )

            Text(
                text = "Expenses",
                style = MaterialTheme.typography.headlineMedium,
                color = MutedDark
            )

            Spacer(modifier = Modifier.height(48.dp))

            GlassCard(
                modifier = Modifier.fillMaxWidth()
            ) {
                Column(
                    modifier = Modifier.fillMaxWidth(),
                    verticalArrangement = Arrangement.spacedBy(Spacing.md)
                ) {
                    Text(
                        text = "Sign In",
                        style = MaterialTheme.typography.headlineSmall,
                        color = ForegroundLight,
                        modifier = Modifier.fillMaxWidth(),
                        textAlign = TextAlign.Center
                    )

                    Spacer(modifier = Modifier.height(Spacing.sm))

                    SparrowTextField(
                        value = email,
                        onValueChange = onEmailChange,
                        label = "Email",
                        placeholder = "Enter your email",
                        keyboardType = KeyboardType.Email,
                        imeAction = ImeAction.Next
                    )

                    SparrowTextField(
                        value = password,
                        onValueChange = onPasswordChange,
                        label = "Password",
                        placeholder = "Enter your password",
                        isPassword = true,
                        imeAction = ImeAction.Done,
                        onImeAction = onLogin
                    )

                    Spacer(modifier = Modifier.height(Spacing.sm))

                    SparrowButton(
                        text = "Sign In",
                        onClick = onLogin,
                        isLoading = isLoading,
                        enabled = email.isNotBlank() && password.isNotBlank()
                    )
                }
            }

            Spacer(modifier = Modifier.weight(1f))

            Text(
                text = "Track your expenses with ease",
                style = MaterialTheme.typography.bodySmall,
                color = MutedDark.copy(alpha = 0.7f)
            )

            Spacer(modifier = Modifier.height(Spacing.md))
        }
    }
}

@Preview(showBackground = true, widthDp = 360, heightDp = 800)
@Composable
private fun LoginScreenPreview() {
    com.sparrow.expenses.ui.theme.SparrowTheme {
        LoginScreenContent(
            email = "user@example.com",
            password = "password123"
        )
    }
}

@Preview(showBackground = true, widthDp = 360, heightDp = 800)
@Composable
private fun LoginScreenEmptyPreview() {
    com.sparrow.expenses.ui.theme.SparrowTheme {
        LoginScreenContent()
    }
}
