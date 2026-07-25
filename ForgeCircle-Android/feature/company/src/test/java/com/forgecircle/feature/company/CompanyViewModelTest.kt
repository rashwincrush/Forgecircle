package com.forgecircle.feature.company

import com.forgecircle.core.domain.model.Company
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.repository.CompanyRepository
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
class CompanyViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private val companyRepository: CompanyRepository = mockk()
    private lateinit var viewModel: CompanyViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        coEvery { companyRepository.getCompanies(any<String>(), any<Int>(), any<Int>()) } returns PaginatedResult(
            items = listOf(Company(id = "1", name = "Test Company")),
            totalCount = 1,
            hasMore = false,
        )
        viewModel = CompanyViewModel(companyRepository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `loads companies on init and exposes them in uiState`() = runTest {
        val state = viewModel.uiState.value

        assertThat(state.companies).hasSize(1)
        assertThat(state.companies.first().name).isEqualTo("Test Company")
        assertThat(state.isLoading).isFalse()
    }
}
