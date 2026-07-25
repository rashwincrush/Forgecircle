package com.forgecircle.feature.placement

import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.PlacementDrive
import com.forgecircle.core.domain.repository.PlacementRepository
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
class PlacementViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private val placementRepository: PlacementRepository = mockk()
    private lateinit var viewModel: PlacementViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        coEvery { placementRepository.getDrives(any<String>(), any<Int>(), any<Int>()) } returns PaginatedResult(
            items = listOf(PlacementDrive(id = "1", title = "Test Drive")),
            totalCount = 1,
            hasMore = false,
        )
        viewModel = PlacementViewModel(placementRepository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `loads drives on init and exposes them in uiState`() = runTest {
        val state = viewModel.uiState.value

        assertThat(state.drives).hasSize(1)
        assertThat(state.drives.first().title).isEqualTo("Test Drive")
        assertThat(state.isLoading).isFalse()
    }
}
