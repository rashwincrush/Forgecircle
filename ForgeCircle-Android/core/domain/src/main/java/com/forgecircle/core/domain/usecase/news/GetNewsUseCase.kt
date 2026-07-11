package com.forgecircle.core.domain.usecase.news

import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.NewsArticle
import com.forgecircle.core.domain.repository.NewsRepository

/**
 * Use case for fetching a paginated list of published news articles.
 */
class GetNewsUseCase(
    private val newsRepository: NewsRepository,
) {
    suspend operator fun invoke(offset: Int = 0, limit: Int = 20): PaginatedResult<NewsArticle> =
        newsRepository.getNews(offset, limit)
}
