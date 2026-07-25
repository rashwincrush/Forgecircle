package com.forgecircle.app.ui

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import com.forgecircle.app.fake.FakeDirectoryRepository
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme
import com.forgecircle.feature.directory.DirectoryScreen
import com.forgecircle.feature.directory.DirectoryViewModel
import org.junit.Rule
import org.junit.Test

class DirectoryScreenTest {

    @get:Rule
    val composeTestRule = createComposeRule()

    @Test
    fun directoryScreen_displaysSearchFieldAndProfileResults() {
        composeTestRule.setContent {
            ForgeCircleTheme {
                DirectoryScreen(viewModel = DirectoryViewModel(FakeDirectoryRepository()))
            }
        }

        composeTestRule.waitUntil(timeoutMillis = 3000) {
            composeTestRule.onNodeWithText("Search alumni").assertIsDisplayed().run { true }
        }

        composeTestRule.onNodeWithText("Test User").assertIsDisplayed()
        composeTestRule.onNodeWithText("Connect").assertIsDisplayed()
    }
}
