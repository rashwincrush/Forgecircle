package com.forgecircle.app.ui

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import com.forgecircle.app.fake.FakeJobRepository
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme
import com.forgecircle.feature.jobs.JobsScreen
import com.forgecircle.feature.jobs.JobsViewModel
import org.junit.Rule
import org.junit.Test

class JobsScreenTest {

    @get:Rule
    val composeTestRule = createComposeRule()

    @Test
    fun jobsScreen_displaysSearchFieldAndJobListings() {
        composeTestRule.setContent {
            ForgeCircleTheme {
                JobsScreen(viewModel = JobsViewModel(FakeJobRepository()))
            }
        }

        composeTestRule.waitUntil(timeoutMillis = 3000) {
            composeTestRule.onNodeWithText("Search jobs").assertIsDisplayed().run { true }
        }

        composeTestRule.onNodeWithText("Android Developer").assertIsDisplayed()
        composeTestRule.onNodeWithText("Acme").assertIsDisplayed()
        composeTestRule.onNodeWithText("Apply").assertIsDisplayed()
    }
}
