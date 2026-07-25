package com.forgecircle.core.data.repository

import app.cash.turbine.test
import com.forgecircle.core.database.dao.ProfileDao
import com.google.common.truth.Truth.assertThat
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.status.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.runTest
import org.junit.Test

class ProfileRepositoryImplTest {

    private val auth: Auth = mockk()
    private val postgrest: Postgrest = mockk(relaxed = true)
    private val storage: io.github.jan.supabase.storage.Storage = mockk(relaxed = true)
    private val profileDao: ProfileDao = mockk(relaxed = true)
    private val repository = ProfileRepositoryImpl(auth, postgrest, storage, profileDao)

    @Test
    fun `getProfile emits mock data when there is no Supabase session`() = runTest {
        every { auth.currentUserOrNull() } returns null

        repository.getProfile().test {
            val profile = awaitItem()
            assertThat(profile).isNotNull()
            assertThat(profile?.fullName).isEqualTo("Alex Morgan")
            awaitComplete()
        }
    }

    @Test
    fun `getProfile emits mock data when session is not authenticated`() = runTest {
        every { auth.currentUserOrNull() } returns mockk { every { id } returns "user-1" }
        every { auth.sessionStatus } returns MutableStateFlow(SessionStatus.NotAuthenticated(isSignOut = false))

        repository.getProfile().test {
            val profile = awaitItem()
            assertThat(profile?.fullName).isEqualTo("Alex Morgan")
        }
    }
}
