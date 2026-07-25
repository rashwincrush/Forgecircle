package com.forgecircle.feature.groups

import com.forgecircle.core.domain.model.Group
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.repository.GroupRepository
import com.google.common.truth.Truth.assertThat
import io.mockk.coEvery
import io.mockk.mockk
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Before
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class GroupsViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private val groupRepository: GroupRepository = mockk()
    private lateinit var viewModel: GroupsViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        coEvery { groupRepository.getGroups(any<String>(), any<Int>(), any<Int>()) } returns PaginatedResult(
            items = listOf(Group(id = "1", name = "Test Group")),
            totalCount = 1,
            hasMore = false,
        )
        viewModel = GroupsViewModel(groupRepository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `loads groups on init and exposes them in uiState`() = runTest {
        val state = viewModel.uiState.value

        assertThat(state.groups).hasSize(1)
        assertThat(state.groups.first().name).isEqualTo("Test Group")
        assertThat(state.isLoading).isFalse()
    }
}
