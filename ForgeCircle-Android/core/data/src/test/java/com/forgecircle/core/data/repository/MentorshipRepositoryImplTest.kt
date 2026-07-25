package com.forgecircle.core.data.repository

import app.cash.turbine.test
import com.google.common.truth.Truth.assertThat
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.test.runTest
import org.junit.Test

class MentorshipRepositoryImplTest {

    private val auth: Auth = mockk()
    private val postgrest: Postgrest = mockk(relaxed = true)
    private val repository = MentorshipRepositoryImpl(auth, postgrest)

    @Test
    fun `getRequestsToMe emits mock data when there is no Supabase session`() = runTest {
        every { auth.currentUserOrNull() } returns null

        repository.getRequestsToMe().test {
            val requests = awaitItem()
            assertThat(requests).isNotEmpty()
            assertThat(requests.first().status).isEqualTo("pending")
            assertThat(requests.first().message).isEqualTo("Would love mentorship on backend system design and career growth in distributed systems.")
            awaitComplete()
        }
    }
}
