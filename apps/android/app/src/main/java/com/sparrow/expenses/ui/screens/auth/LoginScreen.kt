package com.sparrow.expenses.ui.screens.auth

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.systemBarsPadding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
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
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.hilt.navigation.compose.hiltViewModel
import com.sparrow.expenses.ui.components.GlassCard
import com.sparrow.expenses.ui.components.GlassCardVariant
import com.sparrow.expenses.ui.components.GradientBackground
import com.sparrow.expenses.ui.components.SparrowButton
import com.sparrow.expenses.ui.components.SparrowTextField
import com.sparrow.expenses.ui.theme.AccentBlue
import com.sparrow.expenses.ui.theme.AccentCyan
import com.sparrow.expenses.ui.theme.ForegroundLight
import com.sparrow.expenses.ui.theme.MutedDark
import com.sparrow.expenses.ui.theme.OnAccent
import com.sparrow.expenses.ui.theme.OverlayStrong
import com.sparrow.expenses.ui.theme.Radius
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
        if (uiState.isSuccess) onLoginSuccess()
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
                .padding(horizontal = Spacing.lg, vertical = Spacing.ml),
            verticalArrangement = Arrangement.SpaceBetween
        ) {
            LoginHero()

            GlassCard(
                modifier = Modifier.fillMaxWidth(),
                variant = GlassCardVariant.Emphasis,
                cornerRadius = Radius.lg
            ) {
                Column(
                    modifier = Modifier.fillMaxWidth(),
                    verticalArrangement = Arrangement.spacedBy(Spacing.md)
                ) {
                    Text(
                        text = "Sign In",
                        style = MaterialTheme.typography.headlineSmall,
                        color = ForegroundLight
                    )
                    Text(
                        text = "Private household finance cockpit",
                        style = MaterialTheme.typography.bodySmall,
                        color = MutedDark
                    )

                    SparrowTextField(
                        value = uiState.email,
                        onValueChange = viewModel::onEmailChange,
                        label = "Email",
                        placeholder = "name@email.com",
                        keyboardType = KeyboardType.Email,
                        imeAction = ImeAction.Next
                    )
                    SparrowTextField(
                        value = uiState.password,
                        onValueChange = viewModel::onPasswordChange,
                        label = "Password",
                        placeholder = "Enter password",
                        isPassword = true,
                        imeAction = ImeAction.Done,
                        onImeAction = { viewModel.login() }
                    )

                    SparrowButton(
                        text = if (uiState.isLoading) "Signing In..." else "Continue",
                        onClick = { viewModel.login() },
                        isLoading = uiState.isLoading,
                        enabled = uiState.email.isNotBlank() && uiState.password.isNotBlank(),
                        containerColor = AccentBlue
                    )
                }
            }

            Text(
                text = "Sparrow Expenses",
                style = MaterialTheme.typography.labelSmall,
                color = MutedDark.copy(alpha = 0.82f),
                modifier = Modifier.fillMaxWidth(),
                textAlign = TextAlign.Center
            )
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
                contentColor = OnAccent
            )
        }
    }
}

@Composable
private fun LoginHero() {
    Column(verticalArrangement = Arrangement.spacedBy(Spacing.sm)) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(Spacing.s)
        ) {
            Box(
                modifier = Modifier
                    .size(34.dp)
                    .clip(CircleShape)
                    .background(
                        brush = Brush.linearGradient(
                            colors = listOf(AccentCyan.copy(alpha = 0.95f), AccentBlue.copy(alpha = 0.95f))
                        )
                    )
            )
            Text(
                text = "Sparrow",
                style = MaterialTheme.typography.titleMedium,
                color = ForegroundLight,
                fontWeight = FontWeight.SemiBold
            )
        }
        Text(
            text = "Personal Finance\nReimagined",
            style = MaterialTheme.typography.displaySmall,
            color = ForegroundLight,
            lineHeight = 36.sp
        )
        Text(
            text = "Capture fast. Review clearly. Plan confidently.",
            style = MaterialTheme.typography.bodyMedium,
            color = MutedDark
        )
        Box(
            modifier = Modifier
                .fillMaxWidth(0.7f)
                .height(2.dp)
                .clip(RoundedCornerShape(Radius.pill))
                .background(OverlayStrong.copy(alpha = 0.5f))
        )
    }
}

@Preview(showBackground = true, widthDp = 360, heightDp = 800)
@Composable
private fun LoginScreenPreview() {
    com.sparrow.expenses.ui.theme.SparrowTheme {
        GradientBackground {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(Spacing.lg),
                verticalArrangement = Arrangement.SpaceBetween
            ) {
                LoginHero()
                GlassCard(
                    modifier = Modifier.fillMaxWidth(),
                    variant = GlassCardVariant.Emphasis
                ) {
                    Text("Preview", color = ForegroundLight)
                }
                Spacer(modifier = Modifier.height(8.dp))
            }
        }
    }
}
