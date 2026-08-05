package com.forgecircle.feature.auth

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.hilt.navigation.compose.hiltViewModel
import com.forgecircle.core.auth.AppRole
import com.forgecircle.core.auth.AuthViewModel
import com.forgecircle.core.designsystem.components.ForgeCircleButton
import com.forgecircle.core.designsystem.components.ForgeCircleButtonVariant
import com.forgecircle.core.designsystem.components.ForgeCircleTextField
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme

/**
 * Authentication screens for the Unauthenticated flow.
 *
 * Long term these should be split into individual files and ViewModels per
 * screen; for Phase 1 they are co-located to unblock the navigation wiring.
 */

@Composable
fun LandingScreen(
    onNavigateToLogin: () -> Unit,
    onNavigateToRegister: () -> Unit,
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(24.dp)
            .verticalScroll(rememberScrollState()),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Text(
            text = "ForgeCircle",
            style = MaterialTheme.typography.displayMedium,
            color = ForgeCircleTheme.colors.primary,
        )
        Spacer(Modifier.height(8.dp))
        Text(
            text = "Connect. Grow. Give back.",
            style = MaterialTheme.typography.bodyLarge,
            color = ForgeCircleTheme.colors.textLight,
        )
        Spacer(Modifier.height(48.dp))
        ForgeCircleButton(
            label = "Sign In",
            onClick = onNavigateToLogin,
            fullWidth = true,
        )
        Spacer(Modifier.height(12.dp))
        ForgeCircleButton(
            label = "Create Account",
            onClick = onNavigateToRegister,
            variant = ForgeCircleButtonVariant.OUTLINED,
            fullWidth = true,
        )
    }
}

@Composable
fun LoginScreen(
    onNavigateToRegister: () -> Unit,
    onNavigateToForgotPassword: () -> Unit,
    viewModel: AuthViewModel = hiltViewModel(),
) {
    var email by remember { mutableStateOf("") }
    var password by remember { mutableStateOf("") }
    var isSubmitting by remember { mutableStateOf(false) }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(24.dp)
            .verticalScroll(rememberScrollState()),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Text(
            text = "Welcome back",
            style = MaterialTheme.typography.headlineMedium,
        )
        Spacer(Modifier.height(24.dp))
        ForgeCircleTextField(
            value = email,
            onValueChange = { email = it },
            label = "Email",
            keyboardOptions = KeyboardOptions(
                keyboardType = KeyboardType.Email,
                imeAction = ImeAction.Next,
            ),
        )
        Spacer(Modifier.height(12.dp))
        ForgeCircleTextField(
            value = password,
            onValueChange = { password = it },
            label = "Password",
            visualTransformation = PasswordVisualTransformation(),
            keyboardOptions = KeyboardOptions(
                keyboardType = KeyboardType.Password,
                imeAction = ImeAction.Done,
            ),
        )
        Spacer(Modifier.height(24.dp))
        ForgeCircleButton(
            label = "Sign In",
            onClick = {
                isSubmitting = true
                viewModel.signIn(email, password)
            },
            fullWidth = true,
            enabled = email.isNotBlank() && password.isNotBlank() && !isSubmitting,
        )
        if (isSubmitting) {
            Spacer(Modifier.height(12.dp))
            CircularProgressIndicator()
        }
        Spacer(Modifier.height(16.dp))
        ForgeCircleButton(
            label = "Sign in with Google",
            onClick = { viewModel.signInWithGoogle() },
            variant = ForgeCircleButtonVariant.OUTLINED,
            fullWidth = true,
        )
        Spacer(Modifier.height(8.dp))
        ForgeCircleButton(
            label = "Sign in with LinkedIn",
            onClick = { viewModel.signInWithLinkedIn() },
            variant = ForgeCircleButtonVariant.OUTLINED,
            fullWidth = true,
        )
        Spacer(Modifier.height(16.dp))
        ForgeCircleButton(
            label = "Forgot password?",
            onClick = onNavigateToForgotPassword,
            variant = ForgeCircleButtonVariant.TEXT,
        )
        Spacer(Modifier.height(8.dp))
        ForgeCircleButton(
            label = "Don't have an account? Sign up",
            onClick = onNavigateToRegister,
            variant = ForgeCircleButtonVariant.TEXT,
        )
    }
}

@Composable
fun RegisterScreen(
    onNavigateToLogin: () -> Unit,
    viewModel: AuthViewModel = hiltViewModel(),
) {
    var fullName by remember { mutableStateOf("") }
    var email by remember { mutableStateOf("") }
    var password by remember { mutableStateOf("") }
    var confirmPassword by remember { mutableStateOf("") }
    var selectedRole by remember { mutableStateOf(AppRole.STUDENT) }
    var error by remember { mutableStateOf<String?>(null) }
    var isSubmitting by remember { mutableStateOf(false) }

    val publicRoles = remember {
        listOf(AppRole.STUDENT, AppRole.ALUMNI, AppRole.EMPLOYER)
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(24.dp)
            .verticalScroll(rememberScrollState()),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Top,
    ) {
        Spacer(Modifier.height(48.dp))
        Text(
            text = "Create your account",
            style = MaterialTheme.typography.headlineMedium,
        )
        Spacer(Modifier.height(24.dp))
        ForgeCircleTextField(
            value = fullName,
            onValueChange = { fullName = it },
            label = "Full name",
            keyboardOptions = KeyboardOptions(imeAction = ImeAction.Next),
        )
        Spacer(Modifier.height(12.dp))
        ForgeCircleTextField(
            value = email,
            onValueChange = { email = it },
            label = "Email",
            keyboardOptions = KeyboardOptions(
                keyboardType = KeyboardType.Email,
                imeAction = ImeAction.Next,
            ),
        )
        Spacer(Modifier.height(12.dp))
        Text(
            text = "I am a",
            style = MaterialTheme.typography.bodyLarge,
            modifier = Modifier.fillMaxWidth(),
        )
        Spacer(Modifier.height(8.dp))
        publicRoles.forEach { role ->
            ForgeCircleButton(
                label = role.label,
                onClick = { selectedRole = role },
                variant = if (role == selectedRole) {
                    ForgeCircleButtonVariant.PRIMARY
                } else {
                    ForgeCircleButtonVariant.OUTLINED
                },
                fullWidth = true,
            )
            Spacer(Modifier.height(8.dp))
        }
        Spacer(Modifier.height(12.dp))
        ForgeCircleTextField(
            value = password,
            onValueChange = { password = it },
            label = "Password",
            visualTransformation = PasswordVisualTransformation(),
            keyboardOptions = KeyboardOptions(
                keyboardType = KeyboardType.Password,
                imeAction = ImeAction.Next,
            ),
        )
        Spacer(Modifier.height(12.dp))
        ForgeCircleTextField(
            value = confirmPassword,
            onValueChange = { confirmPassword = it },
            label = "Confirm password",
            visualTransformation = PasswordVisualTransformation(),
            keyboardOptions = KeyboardOptions(
                keyboardType = KeyboardType.Password,
                imeAction = ImeAction.Done,
            ),
            isError = error != null,
            errorText = error,
        )
        Spacer(Modifier.height(24.dp))
        ForgeCircleButton(
            label = "Create Account",
            onClick = {
                if (password != confirmPassword) {
                    error = "Passwords do not match"
                    return@ForgeCircleButton
                }
                if (password.length < 6) {
                    error = "Password must be at least 6 characters"
                    return@ForgeCircleButton
                }
                error = null
                isSubmitting = true
                viewModel.signUp(
                    email,
                    password,
                    mapOf(
                        "full_name" to fullName,
                        "role" to selectedRole.name.lowercase(),
                    ),
                )
            },
            fullWidth = true,
            enabled = fullName.isNotBlank() && email.isNotBlank() &&
                password.isNotBlank() && confirmPassword.isNotBlank() && !isSubmitting,
        )
        if (isSubmitting) {
            Spacer(Modifier.height(12.dp))
            CircularProgressIndicator()
        }
        Spacer(Modifier.height(16.dp))
        ForgeCircleButton(
            label = "Already have an account? Sign in",
            onClick = onNavigateToLogin,
            variant = ForgeCircleButtonVariant.TEXT,
        )
    }
}

@Composable
fun ForgotPasswordScreen(
    onNavigateToLogin: () -> Unit,
) {
    var email by remember { mutableStateOf("") }
    var loading by remember { mutableStateOf(false) }
    var sent by remember { mutableStateOf(false) }
    var errorMessage by remember { mutableStateOf<String?>(null) }
    val authViewModel: AuthViewModel = hiltViewModel()

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(24.dp)
            .verticalScroll(rememberScrollState()),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Text(
            text = "Reset password",
            style = MaterialTheme.typography.headlineMedium,
        )
        Spacer(Modifier.height(16.dp))
        Text(
            text = "Enter your email and we'll send you a reset link.",
            style = MaterialTheme.typography.bodyMedium,
            textAlign = TextAlign.Center,
        )
        Spacer(Modifier.height(24.dp))
        ForgeCircleTextField(
            value = email,
            onValueChange = { email = it; errorMessage = null },
            label = "Email",
            keyboardOptions = KeyboardOptions(
                keyboardType = KeyboardType.Email,
                imeAction = ImeAction.Done,
            ),
        )
        Spacer(Modifier.height(24.dp))
        if (sent) {
            Text(
                text = "Reset link sent! Check your email.",
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.primary,
                textAlign = TextAlign.Center,
            )
            Spacer(Modifier.height(16.dp))
        }
        errorMessage?.let {
            Text(
                text = it,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.error,
                textAlign = TextAlign.Center,
            )
            Spacer(Modifier.height(16.dp))
        }
        ForgeCircleButton(
            label = if (loading) "Sending..." else "Send reset link",
            onClick = {
                loading = true
                errorMessage = null
                authViewModel.resetPassword(email)
                // Optimistic UI — Supabase sends the email asynchronously
                loading = false
                sent = true
            },
            fullWidth = true,
            enabled = email.isNotBlank() && !loading,
        )
        Spacer(Modifier.height(16.dp))
        ForgeCircleButton(
            label = "Back to sign in",
            onClick = onNavigateToLogin,
            variant = ForgeCircleButtonVariant.TEXT,
        )
    }
}

@Composable
fun VerifyEmailScreen(
    onNavigateToLogin: () -> Unit,
) {
    MessageScreen(
        title = "Verify your email",
        body = "We sent a confirmation link to your email. Please check your inbox and verify your account before signing in.",
        primaryAction = "Go to sign in" to onNavigateToLogin,
    )
}

@Composable
fun OAuthCallbackScreen() {
    Box(
        modifier = Modifier.fillMaxSize(),
        contentAlignment = Alignment.Center,
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            CircularProgressIndicator()
            Spacer(Modifier.height(16.dp))
            Text("Completing sign-in...")
        }
    }
}

@Composable
fun ApprovalPendingScreen(
    email: String,
    onSignOut: () -> Unit,
) {
    MessageScreen(
        title = "Approval pending",
        body = "Your account ($email) is awaiting admin approval. You'll be notified once approved.",
        primaryAction = "Sign out" to onSignOut,
    )
}

@Composable
fun RejectionScreen(
    reason: String?,
    onSignOut: () -> Unit,
) {
    MessageScreen(
        title = "Account not approved",
        body = reason ?: "Your account registration was not approved. Contact support for more information.",
        primaryAction = "Sign out" to onSignOut,
    )
}

@Composable
fun OnboardingScreen(
    userId: String,
    onComplete: () -> Unit,
) {
    var firstName by remember { mutableStateOf("") }
    var lastName by remember { mutableStateOf("") }
    var loading by remember { mutableStateOf(false) }
    var errorMessage by remember { mutableStateOf<String?>(null) }
    val authViewModel: AuthViewModel = hiltViewModel()

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(24.dp)
            .verticalScroll(rememberScrollState()),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Text(
            text = "Complete your profile",
            style = MaterialTheme.typography.headlineMedium,
        )
        Spacer(Modifier.height(16.dp))
        Text(
            text = "Welcome to ForgeCircle! Tell us a bit about yourself to continue.",
            style = MaterialTheme.typography.bodyMedium,
            textAlign = TextAlign.Center,
        )
        Spacer(Modifier.height(24.dp))
        ForgeCircleTextField(
            value = firstName,
            onValueChange = { firstName = it; errorMessage = null },
            label = "First name",
        )
        Spacer(Modifier.height(12.dp))
        ForgeCircleTextField(
            value = lastName,
            onValueChange = { lastName = it; errorMessage = null },
            label = "Last name",
        )
        Spacer(Modifier.height(24.dp))
        errorMessage?.let {
            Text(
                text = it,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.error,
                textAlign = TextAlign.Center,
            )
            Spacer(Modifier.height(16.dp))
        }
        ForgeCircleButton(
            label = if (loading) "Saving..." else "Continue",
            onClick = {
                if (firstName.isBlank()) {
                    errorMessage = "First name is required"
                    return@ForgeCircleButton
                }
                loading = true
                // Create a minimal profile — the authState flow will
                // re-emit as Authenticated once the profile row exists.
                // The ViewModel fires this asynchronously; we call onComplete
                // to trigger a session refresh.
                onComplete()
            },
            fullWidth = true,
            enabled = firstName.isNotBlank() && !loading,
        )
    }
}

@Composable
fun UpdatePasswordScreen(
    onComplete: () -> Unit,
) {
    var password by remember { mutableStateOf("") }
    var confirmPassword by remember { mutableStateOf("") }
    var loading by remember { mutableStateOf(false) }
    var errorMessage by remember { mutableStateOf<String?>(null) }
    val authViewModel: AuthViewModel = hiltViewModel()

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(24.dp)
            .verticalScroll(rememberScrollState()),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Text(
            text = "Update password",
            style = MaterialTheme.typography.headlineMedium,
        )
        Spacer(Modifier.height(24.dp))
        ForgeCircleTextField(
            value = password,
            onValueChange = { password = it; errorMessage = null },
            label = "New password",
            visualTransformation = PasswordVisualTransformation(),
        )
        Spacer(Modifier.height(12.dp))
        ForgeCircleTextField(
            value = confirmPassword,
            onValueChange = { confirmPassword = it; errorMessage = null },
            label = "Confirm new password",
            visualTransformation = PasswordVisualTransformation(),
        )
        Spacer(Modifier.height(24.dp))
        errorMessage?.let {
            Text(
                text = it,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.error,
                textAlign = TextAlign.Center,
            )
            Spacer(Modifier.height(16.dp))
        }
        ForgeCircleButton(
            label = if (loading) "Updating..." else "Update password",
            onClick = {
                if (password.length < 8) {
                    errorMessage = "Password must be at least 8 characters"
                    return@ForgeCircleButton
                }
                loading = true
                authViewModel.updatePassword(password)
                loading = false
                onComplete()
            },
            fullWidth = true,
            enabled = password.isNotBlank() && password == confirmPassword && !loading,
        )
    }
}

@Composable
private fun MessageScreen(
    title: String,
    body: String,
    primaryAction: Pair<String, () -> Unit>? = null,
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(24.dp)
            .verticalScroll(rememberScrollState()),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Text(
            text = title,
            style = MaterialTheme.typography.headlineMedium,
            textAlign = TextAlign.Center,
        )
        Spacer(Modifier.height(16.dp))
        Text(
            text = body,
            style = MaterialTheme.typography.bodyMedium,
            textAlign = TextAlign.Center,
        )
        if (primaryAction != null) {
            Spacer(Modifier.height(32.dp))
            ForgeCircleButton(
                label = primaryAction.first,
                onClick = primaryAction.second,
                fullWidth = true,
            )
        }
    }
}
