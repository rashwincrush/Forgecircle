package com.forgecircle.feature.mentorship

import app.cash.turbine.test
import com.forgecircle.core.domain.model.MentorshipRelationship
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.MentorshipRepository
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
class MentorshipViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private val mentorshipRepository: MentorshipRepository = mockk()
    private lateinit var viewModel: MentorshipViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        every { mentorshipRepository.getMyRequests() } returns flowOf(emptyList<MentorshipRelationship>())
        every { mentorshipRepository.getRequestsToMe() } returns flowOf(emptyList<MentorshipRelationship>())
        coEvery {
            mentorshipRepository.findMentors(any<String>(), any<List<String>>(), any<Int>(), any<Int>())
        } returns PaginatedResult(
            items = listOf(Profile(id = "1", email = "mentor@example.com", fullName = "Test Mentor")),
            totalCount = 1,
            hasMore = false,
        )
        coEvery { mentorshipRepository.sendRequest(any<String>(), any<String>()) } returns MentorshipRelationship(
            id = "r1",
            mentorId = "1",
            menteeId = "u1",
        )
        viewModel = MentorshipViewModel(mentorshipRepository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `loads mentors on init and exposes them in uiState`() = runTest {
        val state = viewModel.uiState.value

        assertThat(state.mentors).hasSize(1)
        assertThat(state.mentors.first().fullName).isEqualTo("Test Mentor")
        assertThat(state.isLoading).isFalse()
    }

    @Test
    fun `sendRequest clears request message`() = runTest {
        viewModel.updateRequestMessage("I would love to learn from you")

        viewModel.sendRequest("1")
        advanceUntilIdle()

        assertThat(viewModel.uiState.value.requestMessage).isEmpty()
    }

    @Test
    fun `requestsToMe flow is exposed`() = runTest {
        viewModel.requestsToMe.test {
            val requests = awaitItem()
            assertThat(requests).isEmpty()
        }
    }
}
