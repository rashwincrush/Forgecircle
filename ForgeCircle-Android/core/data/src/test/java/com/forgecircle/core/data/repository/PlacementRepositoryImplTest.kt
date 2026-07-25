package com.forgecircle.core.data.repository

import com.google.common.truth.Truth.assertThat
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.test.runTest
import org.junit.Test

class PlacementRepositoryImplTest {

    private val auth: Auth = mockk()
    private val postgrest: Postgrest = mockk(relaxed = true)
    private val repository = PlacementRepositoryImpl(auth, postgrest)

    @Test
    fun `getDrives returns mock data when there is no Supabase session`() = runTest {
        every { auth.currentUserOrNull() } returns null

        val result = repository.getDrives(
            status = null,
            offset = 0,
            limit = 20,
        )

        assertThat(result.items).isNotEmpty()
        assertThat(result.items.first().title).isEqualTo("Software Engineer Intern")
        assertThat(result.totalCount).isEqualTo(result.items.size)
        assertThat(result.hasMore).isFalse()
    }
}
