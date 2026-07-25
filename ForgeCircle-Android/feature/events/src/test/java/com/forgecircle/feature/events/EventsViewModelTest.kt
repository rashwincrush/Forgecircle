package com.forgecircle.feature.events

import com.forgecircle.core.domain.model.Event
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.repository.EventRepository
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
class EventsViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private val eventRepository: EventRepository = mockk()
    private lateinit var viewModel: EventsViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        every { eventRepository.getMyRegistrations() } returns flowOf(emptyList<Event>())
        coEvery { eventRepository.getEvents(any<Int>(), any<Int>()) } returns PaginatedResult(
            items = listOf(Event(id = "1", title = "Test Event")),
            totalCount = 1,
            hasMore = false,
        )
        viewModel = EventsViewModel(eventRepository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `loads events on init and exposes them in uiState`() = runTest {
        val state = viewModel.uiState.value

        assertThat(state.events).hasSize(1)
        assertThat(state.events.first().title).isEqualTo("Test Event")
        assertThat(state.isLoading).isFalse()
    }
}
