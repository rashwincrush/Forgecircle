package com.forgecircle.core.data.repository

import com.forgecircle.core.database.dao.JobDao
import com.google.common.truth.Truth.assertThat
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import io.mockk.coEvery
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.test.runTest
import org.junit.Test

class JobRepositoryImplTest {

    private val auth: Auth = mockk()
    private val postgrest: Postgrest = mockk(relaxed = true)
    private val jobDao: JobDao = mockk(relaxed = true)
    private val repository = JobRepositoryImpl(auth, postgrest, jobDao)

    @Test
    fun `getJobs returns mock data when there is no Supabase session and cache is empty`() = runTest {
        every { auth.currentUserOrNull() } returns null
        coEvery { jobDao.getAll() } returns emptyList()

        val result = repository.getJobs(
            query = null,
            filters = emptyMap(),
            offset = 0,
            limit = 20,
        )

        assertThat(result.items).isNotEmpty()
        assertThat(result.items.first().title).isEqualTo("Senior Android Developer")
        assertThat(result.totalCount).isEqualTo(result.items.size)
        assertThat(result.hasMore).isFalse()
    }
}
