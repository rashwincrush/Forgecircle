package com.forgecircle.core.data.repository

import com.forgecircle.core.domain.model.NewsArticle
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.repository.NewsRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.Order
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [NewsRepository] backed by Supabase.
 *
 * Uses the `news` table for published news articles.
 */
@Singleton
class NewsRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
) : NewsRepository {

    override suspend fun getNews(offset: Int, limit: Int): PaginatedResult<NewsArticle> {
        if (auth.currentUserOrNull() == null) {
            return PaginatedResult(emptyList(), 0, false)
        }
        return try {
            val results = postgrest
                .from("news")
                .select {
                    filter {
                        eq("status", "published")
                    }
                    order("published_at", Order.DESCENDING)
                    range(offset.toLong()..(offset + limit - 1).toLong())
                }
                .decodeList<NewsArticle>()

            PaginatedResult(
                items = results,
                totalCount = results.size,
                hasMore = results.size == limit,
                nextOffset = if (results.size == limit) offset + limit else null,
            )
        } catch (e: Exception) {
            Timber.e(e, "Failed to load news")
            PaginatedResult(emptyList(), 0, false)
        }
    }

    override fun getNewsStream(): Flow<List<NewsArticle>> = flow {
        try {
            val results = postgrest
                .from("news")
                .select {
                    filter {
                        eq("status", "published")
                    }
                    order("published_at", Order.DESCENDING)
                }
                .decodeList<NewsArticle>()
            emit(results)
        } catch (e: Exception) {
            Timber.e(e, "Failed to load news stream")
            emit(emptyList())
        }
    }

    override suspend fun getNewsBySlug(slug: String): NewsArticle? {
        return try {
            postgrest
                .from("news")
                .select {
                    filter {
                        eq("slug", slug)
                        eq("status", "published")
                    }
                }
                .decodeSingleOrNull<NewsArticle>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load news by slug")
            null
        }
    }
}
