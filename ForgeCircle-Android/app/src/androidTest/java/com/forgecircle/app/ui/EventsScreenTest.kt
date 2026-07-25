package com.forgecircle.app.ui

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import com.forgecircle.app.fake.FakeEventRepository
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme
import com.forgecircle.feature.events.EventsScreen
import com.forgecircle.feature.events.EventsViewModel
import org.junit.Rule
import org.junit.Test

class EventsScreenTest {

    @get:Rule
    val composeTestRule = createComposeRule()

    @Test
    fun eventsScreen_displaysEventsTitleAndEventListings() {
        composeTestRule.setContent {
            ForgeCircleTheme {
                EventsScreen(viewModel = EventsViewModel(FakeEventRepository()))
            }
        }

        composeTestRule.waitUntil(timeoutMillis = 3000) {
            composeTestRule.onNodeWithText("Events").assertIsDisplayed().run { true }
        }

        composeTestRule.onNodeWithText("Alumni Networking Meet").assertIsDisplayed()
        composeTestRule.onNodeWithText("RSVP").assertIsDisplayed()
    }
}
