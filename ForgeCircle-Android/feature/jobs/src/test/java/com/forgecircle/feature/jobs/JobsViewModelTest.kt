package com.forgecircle.feature.jobs

import com.forgecircle.core.domain.model.Job
import com.forgecircle.core.domain.model.JobApplication
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.repository.JobRepository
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
class JobsViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private val jobRepository: JobRepository = mockk()
    private lateinit var viewModel: JobsViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        every { jobRepository.getMyApplications() } returns flowOf(emptyList<JobApplication>())
        coEvery {
            jobRepository.getJobs(any<String>(), any<Map<String, String>>(), any<Int>(), any<Int>())
        } returns PaginatedResult(
            items = listOf(Job(id = "1", title = "Test Job")),
            totalCount = 1,
            hasMore = false,
        )
        viewModel = JobsViewModel(jobRepository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `loads jobs on init and exposes them in uiState`() = runTest {
        val state = viewModel.uiState.value

        assertThat(state.jobs).hasSize(1)
        assertThat(state.jobs.first().title).isEqualTo("Test Job")
        assertThat(state.isLoading).isFalse()
        assertThat(state.error).isNull()
    }

    @Test
    fun `onQueryChange updates query and reloads jobs`() = runTest {
        viewModel.onQueryChange("engineer")

        val state = viewModel.uiState.value
        assertThat(state.query).isEqualTo("engineer")
        assertThat(state.jobs).hasSize(1)
    }
}
