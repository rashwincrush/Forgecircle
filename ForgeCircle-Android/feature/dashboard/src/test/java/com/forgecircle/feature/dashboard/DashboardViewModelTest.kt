package com.forgecircle.feature.dashboard

import com.forgecircle.core.auth.AppRole
import com.google.common.truth.Truth.assertThat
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
class DashboardViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private lateinit var viewModel: DashboardViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        viewModel = DashboardViewModel()
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `loadForRole populates stats and welcome message for student`() = runTest {
        viewModel.loadForRole(AppRole.STUDENT, "Alex")

        val state = viewModel.uiState.value
        assertThat(state.welcomeMessage).isEqualTo("Welcome back, Alex")
        assertThat(state.stats).isNotEmpty()
        assertThat(state.quickActions).isNotEmpty()
        assertThat(state.isLoading).isFalse()
    }

    @Test
    fun `loadForRole returns admin stats for admin role`() = runTest {
        viewModel.loadForRole(AppRole.ADMIN, "Admin")

        val state = viewModel.uiState.value
        assertThat(state.stats).hasSize(6)
        assertThat(state.quickActions).hasSize(3)
    }
}
