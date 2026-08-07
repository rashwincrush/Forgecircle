package com.forgecircle.feature.directory

import com.forgecircle.core.domain.model.Connection
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.DirectoryRepository
import io.github.jan.supabase.auth.Auth
import com.google.common.truth.Truth.assertThat
import io.mockk.coEvery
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
class DirectoryViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private val directoryRepository: DirectoryRepository = mockk()
    private val auth: Auth = mockk(relaxed = true)
    private lateinit var viewModel: DirectoryViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        every { directoryRepository.getConnections() } returns flowOf(emptyList<Connection>())
        every { directoryRepository.getBookmarks() } returns flowOf(emptyList<Profile>())
        coEvery {
            directoryRepository.searchDirectory(any<String>(), any<Map<String, String>>(), any<Int>(), any<Int>())
        } returns PaginatedResult(
            items = listOf(Profile(id = "1", email = "test@example.com", fullName = "Test User")),
            totalCount = 1,
            hasMore = false,
        )
        viewModel = DirectoryViewModel(directoryRepository, auth)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `loads directory on init and exposes profiles in uiState`() = runTest {
        val state = viewModel.uiState.value

        assertThat(state.profiles).hasSize(1)
        assertThat(state.profiles.first().fullName).isEqualTo("Test User")
        assertThat(state.isLoading).isFalse()
    }

    @Test
    fun `onQueryChange updates query and reloads directory`() = runTest {
        viewModel.onQueryChange("engineer")

        val state = viewModel.uiState.value
        assertThat(state.query).isEqualTo("engineer")
        assertThat(state.profiles).hasSize(1)
    }
}
