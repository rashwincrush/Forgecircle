package com.forgecircle.feature.alumnigiving

import app.cash.turbine.test
import com.forgecircle.core.domain.model.GivingCampaign
import com.forgecircle.core.domain.model.GivingContribution
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.repository.AlumniGivingRepository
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
class AlumniGivingViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private val alumniGivingRepository: AlumniGivingRepository = mockk()
    private lateinit var viewModel: AlumniGivingViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        every { alumniGivingRepository.getMyContributions() } returns flowOf(emptyList<GivingContribution>())
        coEvery { alumniGivingRepository.getCampaigns(any<Int>(), any<Int>()) } returns PaginatedResult(
            items = listOf(GivingCampaign(id = "1", title = "Test Campaign")),
            totalCount = 1,
            hasMore = false,
        )
        viewModel = AlumniGivingViewModel(alumniGivingRepository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `loads campaigns on init and exposes them in uiState`() = runTest {
        val state = viewModel.uiState.value

        assertThat(state.campaigns).hasSize(1)
        assertThat(state.campaigns.first().title).isEqualTo("Test Campaign")
        assertThat(state.isLoading).isFalse()
    }

    @Test
    fun `myContributions flow is exposed`() = runTest {
        viewModel.myContributions.test {
            val contributions = awaitItem()
            assertThat(contributions).isEmpty()
        }
    }
}
