package com.forgecircle.app.ui

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import com.forgecircle.app.fake.FakeMessageRepository
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme
import com.forgecircle.feature.messages.MessagesScreen
import com.forgecircle.feature.messages.MessagesViewModel
import org.junit.Rule
import org.junit.Test

class MessagesScreenTest {

    @get:Rule
    val composeTestRule = createComposeRule()

    @Test
    fun messagesScreen_displaysConversationListAndOpensChat() {
        composeTestRule.setContent {
            ForgeCircleTheme {
                MessagesScreen(viewModel = MessagesViewModel(FakeMessageRepository()))
            }
        }

        composeTestRule.waitUntil(timeoutMillis = 3000) {
            composeTestRule.onNodeWithText("Messages").assertIsDisplayed().run { true }
        }

        composeTestRule.onNodeWithText("Hello there").assertIsDisplayed()

        composeTestRule.onNodeWithText("Hello there").performClick()

        composeTestRule.waitUntil(timeoutMillis = 3000) {
            composeTestRule.onNodeWithText("Hi, how are you?").assertIsDisplayed().run { true }
        }

        composeTestRule.onNodeWithText("Type a message...").assertIsDisplayed()
        composeTestRule.onNodeWithText("Send").assertIsDisplayed()
    }
}
