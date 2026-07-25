package com.forgecircle.feature.profile

import app.cash.turbine.test
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.ProfileRepository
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
class ProfileViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private val profileRepository: ProfileRepository = mockk()
    private lateinit var viewModel: ProfileViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        every { profileRepository.getProfile() } returns flowOf(
            Profile(id = "1", email = "test@example.com", fullName = "Test User"),
        )
        coEvery { profileRepository.updateProfile(any<Map<String, Any?>>()) } returns Profile(
            id = "1",
            email = "test@example.com",
            fullName = "Updated User",
        )
        coEvery { profileRepository.uploadAvatar(any<ByteArray>(), any<String>()) } returns Profile(
            id = "1",
            email = "test@example.com",
            fullName = "Test User",
        )
        viewModel = ProfileViewModel(profileRepository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `profile flow updates uiState`() = runTest {
        val state = viewModel.uiState.value
        assertThat(state.profile?.fullName).isEqualTo("Test User")
        assertThat(state.isLoading).isFalse()
    }

    @Test
    fun `updateProfile updates uiState with returned profile`() = runTest {
        viewModel.updateProfile(mapOf("fullName" to "Updated User"))
        advanceUntilIdle()

        val state = viewModel.uiState.value
        assertThat(state.profile?.fullName).isEqualTo("Updated User")
        assertThat(state.isLoading).isFalse()
    }
}
