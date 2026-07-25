package com.forgecircle.app.ui

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import com.forgecircle.core.auth.AppRole
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme
import com.forgecircle.feature.dashboard.DashboardScreen
import com.forgecircle.feature.dashboard.DashboardViewModel
import org.junit.Rule
import org.junit.Test

class DashboardScreenTest {

    @get:Rule
    val composeTestRule = createComposeRule()

    @Test
    fun dashboardScreen_displaysWelcomeMessageAndStatCards() {
        composeTestRule.setContent {
            ForgeCircleTheme {
                DashboardScreen(
                    userId = "u1",
                    role = AppRole.STUDENT,
                    displayName = "Test User",
                    viewModel = DashboardViewModel(),
                    onNavigate = {},
                )
            }
        }

        composeTestRule.waitUntil(timeoutMillis = 3000) {
            composeTestRule.onNodeWithText("Welcome back, Test User").assertIsDisplayed().run { true }
        }

        composeTestRule.onNodeWithText("Open Jobs").assertIsDisplayed()
        composeTestRule.onNodeWithText("Upcoming Events").assertIsDisplayed()
        composeTestRule.onNodeWithText("Quick Actions").assertIsDisplayed()
    }
}
