package com.sparrow.expenses.ui.components

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import com.sparrow.expenses.ui.theme.AccentBlue
import com.sparrow.expenses.ui.theme.CardBackgroundLight
import com.sparrow.expenses.ui.theme.ForegroundLight
import com.sparrow.expenses.ui.theme.GlassBorderDark
import com.sparrow.expenses.ui.theme.MutedDark
import com.sparrow.expenses.ui.theme.StatusNegative

@Composable
fun SparrowTextField(
    value: String,
    onValueChange: (String) -> Unit,
    label: String,
    modifier: Modifier = Modifier,
    placeholder: String = "",
    isPassword: Boolean = false,
    keyboardType: KeyboardType = KeyboardType.Text,
    imeAction: ImeAction = ImeAction.Next,
    onImeAction: () -> Unit = {},
    isError: Boolean = false,
    errorMessage: String? = null,
    enabled: Boolean = true,
    singleLine: Boolean = true,
    maxLines: Int = 1
) {
    OutlinedTextField(
        value = value,
        onValueChange = onValueChange,
        label = { Text(label) },
        placeholder = { Text(placeholder, color = MutedDark.copy(alpha = 0.5f)) },
        modifier = modifier.fillMaxWidth(),
        enabled = enabled,
        singleLine = singleLine,
        maxLines = maxLines,
        isError = isError,
        supportingText = if (isError && errorMessage != null) {
            { Text(errorMessage, color = StatusNegative) }
        } else null,
        visualTransformation = if (isPassword) {
            PasswordVisualTransformation()
        } else {
            VisualTransformation.None
        },
        keyboardOptions = KeyboardOptions(
            keyboardType = keyboardType,
            imeAction = imeAction
        ),
        keyboardActions = KeyboardActions(
            onDone = { onImeAction() },
            onNext = { onImeAction() },
            onGo = { onImeAction() }
        ),
        colors = OutlinedTextFieldDefaults.colors(
            focusedTextColor = ForegroundLight,
            unfocusedTextColor = ForegroundLight,
            disabledTextColor = MutedDark,
            focusedContainerColor = CardBackgroundLight,
            unfocusedContainerColor = CardBackgroundLight,
            disabledContainerColor = CardBackgroundLight.copy(alpha = 0.6f),
            focusedBorderColor = AccentBlue,
            unfocusedBorderColor = GlassBorderDark,
            errorBorderColor = StatusNegative,
            focusedLabelColor = AccentBlue,
            unfocusedLabelColor = MutedDark,
            errorLabelColor = StatusNegative,
            cursorColor = AccentBlue
        )
    )
}
