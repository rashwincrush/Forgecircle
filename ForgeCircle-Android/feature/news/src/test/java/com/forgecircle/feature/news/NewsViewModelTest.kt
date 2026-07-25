package com.forgecircle.feature.news

import com.forgecircle.core.domain.model.NewsArticle
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.repository.NewsRepository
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
class NewsViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private val newsRepository: NewsRepository = mockk()
    private lateinit var viewModel: NewsViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        coEvery { newsRepository.getNews(any<Int>(), any<Int>()) } returns PaginatedResult(
            items = listOf(NewsArticle(id = "1", title = "Test Article", slug = "test-article")),
            totalCount = 1,
            hasMore = false,
        )
        viewModel = NewsViewModel(newsRepository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `loads news on init and exposes articles in uiState`() = runTest {
        val state = viewModel.uiState.value

        assertThat(state.articles).hasSize(1)
        assertThat(state.articles.first().title).isEqualTo("Test Article")
        assertThat(state.isLoading).isFalse()
    }
}
