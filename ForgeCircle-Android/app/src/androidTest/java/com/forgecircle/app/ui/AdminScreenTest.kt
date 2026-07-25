package com.forgecircle.app.ui

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import com.forgecircle.app.fake.FakeAdminRepository
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme
import com.forgecircle.feature.admin.AdminScreen
import com.forgecircle.feature.admin.AdminViewModel
import org.junit.Rule
import org.junit.Test

class AdminScreenTest {

    @get:Rule
    val composeTestRule = createComposeRule()

    @Test
    fun adminScreen_displaysWorklistAndActionButtons() {
        composeTestRule.setContent {
            ForgeCircleTheme {
                AdminScreen(viewModel = AdminViewModel(FakeAdminRepository()))
            }
        }

        composeTestRule.waitUntil(timeoutMillis = 3000) {
            composeTestRule.onNodeWithText("Admin Worklist").assertIsDisplayed().run { true }
        }

        composeTestRule.onNodeWithText("Pending approvals: 1").assertIsDisplayed()
        composeTestRule.onNodeWithText("Test User").assertIsDisplayed()
        composeTestRule.onNodeWithText("Approve").assertIsDisplayed()
        composeTestRule.onNodeWithText("Reject").assertIsDisplayed()
        composeTestRule.onNodeWithText("Block").assertIsDisplayed()
    }
}
