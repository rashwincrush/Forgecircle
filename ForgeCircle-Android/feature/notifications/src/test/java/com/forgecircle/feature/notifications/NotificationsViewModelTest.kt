package com.forgecircle.feature.notifications

import app.cash.turbine.test
import com.forgecircle.core.domain.model.NotificationItem
import com.forgecircle.core.domain.repository.NotificationRepository
import com.google.common.truth.Truth.assertThat
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Before
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class NotificationsViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private val notificationRepository: NotificationRepository = mockk()
    private lateinit var viewModel: NotificationsViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        every { notificationRepository.getNotifications() } returns flowOf(
            listOf(NotificationItem(id = "1", userId = "u1", type = "test", title = "Test Notification", body = "Test body")),
        )
        every { notificationRepository.getUnreadCount() } returns flowOf(1)
        viewModel = NotificationsViewModel(notificationRepository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `notifications flow emits values and unread count is populated`() = runTest {
        viewModel.notifications.test {
            val notifications = awaitItem()
            assertThat(notifications).hasSize(1)
            assertThat(notifications.first().title).isEqualTo("Test Notification")
        }

        viewModel.unreadCount.test {
            assertThat(awaitItem()).isEqualTo(1)
        }
    }
}
