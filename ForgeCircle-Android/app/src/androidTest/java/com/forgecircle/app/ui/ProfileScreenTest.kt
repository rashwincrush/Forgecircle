package com.forgecircle.app.ui

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import com.forgecircle.app.fake.FakeProfileRepository
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme
import com.forgecircle.feature.profile.ProfileScreen
import com.forgecircle.feature.profile.ProfileViewModel
import org.junit.Rule
import org.junit.Test

class ProfileScreenTest {

    @get:Rule
    val composeTestRule = createComposeRule()

    @Test
    fun profileScreen_displaysProfileDetails() {
        composeTestRule.setContent {
            ForgeCircleTheme {
                ProfileScreen(viewModel = ProfileViewModel(FakeProfileRepository()))
            }
        }

        composeTestRule.waitUntil(timeoutMillis = 3000) {
            composeTestRule.onNodeWithText("Test User").assertIsDisplayed().run { true }
        }

        composeTestRule.onNodeWithText("test@forgecircle.app").assertIsDisplayed()
        composeTestRule.onNodeWithText("Role: Alumni").assertIsDisplayed()
        composeTestRule.onNodeWithText("Senior Engineer").assertIsDisplayed()
    }
}
