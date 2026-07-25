package com.forgecircle.core.data.repository

import com.google.common.truth.Truth.assertThat
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.test.runTest
import org.junit.Test

class AlumniGivingRepositoryImplTest {

    private val auth: Auth = mockk()
    private val postgrest: Postgrest = mockk(relaxed = true)
    private val repository = AlumniGivingRepositoryImpl(auth, postgrest)

    @Test
    fun `getCampaigns returns mock data when there is no Supabase session`() = runTest {
        every { auth.currentUserOrNull() } returns null

        val result = repository.getCampaigns(
            offset = 0,
            limit = 20,
        )

        assertThat(result.items).isNotEmpty()
        assertThat(result.items.first().title).isEqualTo("Annual Alumni Scholarship Fund")
        assertThat(result.totalCount).isEqualTo(result.items.size)
        assertThat(result.hasMore).isFalse()
    }
}
