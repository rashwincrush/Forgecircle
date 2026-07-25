package com.forgecircle.feature.admin

import app.cash.turbine.test
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.AdminRepository
import com.google.common.truth.Truth.assertThat
import io.mockk.coEvery
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Before
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class AdminViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private val adminRepository: AdminRepository = mockk()
    private lateinit var viewModel: AdminViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        every { adminRepository.getWorklist() } returns flowOf(
            listOf(Profile(id = "1", email = "pending@example.com", fullName = "Pending User")),
        )
        coEvery { adminRepository.approveUser(any<String>()) } returns Profile(
            id = "1",
            email = "pending@example.com",
            fullName = "Pending User",
        )
        coEvery { adminRepository.rejectUser(any<String>()) } returns true
        coEvery { adminRepository.blockUser(any<String>()) } returns Profile(
            id = "1",
            email = "pending@example.com",
            fullName = "Pending User",
        )
        viewModel = AdminViewModel(adminRepository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `worklist flow is exposed`() = runTest {
        viewModel.worklist.test {
            val worklist = awaitItem()
            assertThat(worklist).hasSize(1)
            assertThat(worklist.first().fullName).isEqualTo("Pending User")
        }
    }

    @Test
    fun `approveUser launches without error`() = runTest {
        viewModel.approveUser("1")
        advanceUntilIdle()

        assertThat(viewModel.uiState.value.error).isNull()
    }
}
