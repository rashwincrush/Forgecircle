package com.forgecircle.feature.messages

import app.cash.turbine.test
import com.forgecircle.core.domain.model.Conversation
import com.forgecircle.core.domain.model.ConversationParticipant
import com.forgecircle.core.domain.model.Message
import com.forgecircle.core.domain.repository.MessageRepository
import com.google.common.truth.Truth.assertThat
import io.mockk.coEvery
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Before
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class MessagesViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private val messageRepository: MessageRepository = mockk()
    private lateinit var viewModel: MessagesViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        every { messageRepository.getConversations() } returns flowOf(
            listOf(
                Conversation(
                    id = "1",
                    lastMessage = Message(
                        id = "m1",
                        conversationId = "1",
                        senderId = "u1",
                        content = "Test message",
                    ),
                    participants = listOf(
                        ConversationParticipant(userId = "u1"),
                    ),
                )
            )
        )
        every { messageRepository.getMessages(any<String>()) } returns flowOf(emptyList<Message>())
        coEvery { messageRepository.sendMessage(any<String>(), any<String>()) } returns Message(
            id = "m2",
            conversationId = "1",
            senderId = "u1",
            content = "hello",
        )
        viewModel = MessagesViewModel(messageRepository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `conversations flow is exposed`() = runTest {
        viewModel.conversations.test {
            val conversations = awaitItem()
            assertThat(conversations).hasSize(1)
            assertThat(conversations.first().lastMessage?.content).isEqualTo("Test message")
        }
    }

    @Test
    fun `sendMessage clears draft`() = runTest {
        viewModel.selectConversation("1")
        viewModel.updateDraft("hello")

        viewModel.sendMessage()
        advanceUntilIdle()

        assertThat(viewModel.uiState.value.draftMessage).isEmpty()
    }
}
