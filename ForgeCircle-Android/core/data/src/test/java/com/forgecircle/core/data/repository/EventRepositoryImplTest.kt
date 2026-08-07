package com.forgecircle.core.data.repository

import com.forgecircle.core.database.dao.EventDao
import com.google.common.truth.Truth.assertThat
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import io.mockk.coEvery
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.test.runTest
import org.junit.Test

class EventRepositoryImplTest {

    private val auth: Auth = mockk()
    private val postgrest: Postgrest = mockk(relaxed = true)
    private val eventDao: EventDao = mockk(relaxed = true)
    private val repository = EventRepositoryImpl(auth, postgrest, eventDao)

    @Test
    fun `getEvents returns empty result when there is no Supabase session and cache is empty`() = runTest {
        every { auth.currentUserOrNull() } returns null
        coEvery { eventDao.getAll() } returns emptyList()

        val result = repository.getEvents(
            offset = 0,
            limit = 20,
        )

        assertThat(result.items).isEmpty()
        assertThat(result.totalCount).isEqualTo(0)
        assertThat(result.hasMore).isFalse()
    }
}
