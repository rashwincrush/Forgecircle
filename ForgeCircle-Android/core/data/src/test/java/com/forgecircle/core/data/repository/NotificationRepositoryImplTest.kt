package com.forgecircle.core.data.repository

import app.cash.turbine.test
import com.forgecircle.core.database.dao.NotificationDao
import com.google.common.truth.Truth.assertThat
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.test.runTest
import org.junit.Test

class NotificationRepositoryImplTest {

    private val auth: Auth = mockk()
    private val postgrest: Postgrest = mockk(relaxed = true)
    private val notificationDao: NotificationDao = mockk(relaxed = true)
    private val repository = NotificationRepositoryImpl(auth, postgrest, notificationDao)

    @Test
    fun `getNotifications emits mock data when there is no Supabase session`() = runTest {
        every { auth.currentUserOrNull() } returns null

        repository.getNotifications().test {
            val items = awaitItem()
            assertThat(items).isNotEmpty()
            assertThat(items.first().title).isEqualTo("New job matches your profile")
            awaitComplete()
        }
    }
}
