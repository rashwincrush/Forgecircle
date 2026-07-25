package com.forgecircle.app.ui

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performTextInput
import com.forgecircle.app.fake.fakeAuthViewModel
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme
import com.forgecircle.feature.auth.LoginScreen
import org.junit.Rule
import org.junit.Test

class LoginScreenTest {

    @get:Rule
    val composeTestRule = createComposeRule()

    @Test
    fun loginScreen_showsEmailAndPasswordFieldsAndSignInButton() {
        composeTestRule.setContent {
            ForgeCircleTheme {
                LoginScreen(
                    onNavigateToRegister = {},
                    onNavigateToForgotPassword = {},
                    viewModel = fakeAuthViewModel(),
                )
            }
        }

        composeTestRule.onNodeWithText("Welcome back").assertIsDisplayed()
        composeTestRule.onNodeWithText("Email").assertIsDisplayed()
        composeTestRule.onNodeWithText("Password").assertIsDisplayed()
        composeTestRule.onNodeWithText("Sign In").assertIsDisplayed().assertIsNotEnabled()
    }

    @Test
    fun loginScreen_signInButtonEnabledWhenEmailAndPasswordAreEntered() {
        composeTestRule.setContent {
            ForgeCircleTheme {
                LoginScreen(
                    onNavigateToRegister = {},
                    onNavigateToForgotPassword = {},
                    viewModel = fakeAuthViewModel(),
                )
            }
        }

        composeTestRule.onNodeWithText("Email").performTextInput("test@forgecircle.app")
        composeTestRule.onNodeWithText("Password").performTextInput("password123")

        composeTestRule.onNodeWithText("Sign In").assertIsEnabled()
    }
}
