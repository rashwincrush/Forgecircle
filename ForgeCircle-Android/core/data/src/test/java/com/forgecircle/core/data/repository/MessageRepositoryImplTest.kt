package com.forgecircle.core.data.repository

import app.cash.turbine.test
import com.forgecircle.core.database.dao.MessageDao
import com.google.common.truth.Truth.assertThat
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.test.runTest
import org.junit.Test

class MessageRepositoryImplTest {

    private val auth: Auth = mockk()
    private val postgrest: Postgrest = mockk(relaxed = true)
    private val messageDao: MessageDao = mockk(relaxed = true)
    private val repository = MessageRepositoryImpl(auth, postgrest, messageDao)

    @Test
    fun `getConversations emits mock data when there is no Supabase session`() = runTest {
        every { auth.currentUserOrNull() } returns null

        repository.getConversations().test {
            val conversations = awaitItem()
            assertThat(conversations).isNotEmpty()
            assertThat(conversations.first().lastMessage?.content).isEqualTo("Are you attending the alumni mixer next week? I'd love to catch up.")
            awaitComplete()
        }
    }

    @Test
    fun `getMessages emits cached messages from DAO`() = runTest {
        every { messageDao.observeByConversation(any<String>()) } returns flowOf(emptyList())

        repository.getMessages("conv-1").test {
            val messages = awaitItem()
            assertThat(messages).isEmpty()
        }
    }
}
