package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.NewsArticle
import com.forgecircle.core.domain.model.PaginatedResult
import kotlinx.coroutines.flow.Flow

/**
 * Repository for news articles.
 */
interface NewsRepository {

    /**
     * Get a paginated list of published news articles.
     * @param offset Pagination offset.
     * @param limit Maximum number of results.
     */
    suspend fun getNews(offset: Int = 0, limit: Int = 20): PaginatedResult<NewsArticle>

    /** Get a reactive stream of published news articles. */
    fun getNewsStream(): Flow<List<NewsArticle>>

    /**
     * Fetch a single news article by its slug.
     * @return The [NewsArticle], or `null` if not found.
     */
    suspend fun getNewsBySlug(slug: String): NewsArticle?
}
