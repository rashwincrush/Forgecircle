package com.forgecircle.core.data.repository

import com.forgecircle.core.database.dao.GroupDao
import com.google.common.truth.Truth.assertThat
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import io.mockk.coEvery
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.test.runTest
import org.junit.Test

class GroupRepositoryImplTest {

    private val auth: Auth = mockk()
    private val postgrest: Postgrest = mockk(relaxed = true)
    private val groupDao: GroupDao = mockk(relaxed = true)
    private val repository = GroupRepositoryImpl(auth, postgrest, groupDao)

    @Test
    fun `getGroups returns mock data when there is no Supabase session and cache is empty`() = runTest {
        every { auth.currentUserOrNull() } returns null
        coEvery { groupDao.getAll() } returns emptyList()

        val result = repository.getGroups(
            query = null,
            offset = 0,
            limit = 20,
        )

        assertThat(result.items).isNotEmpty()
        assertThat(result.items.first().name).isEqualTo("Computer Science Alumni")
        assertThat(result.totalCount).isEqualTo(result.items.size)
        assertThat(result.hasMore).isFalse()
    }
}
