package com.forgecircle.core.domain.model

import kotlinx.serialization.Serializable

/**
 * News article model. Maps to the `news_articles` table in Supabase.
 */
@Serializable
data class NewsArticle(
    val id: String,
    val title: String,
    val slug: String,
    val excerpt: String? = null,
    val content: String? = null,
    val imageUrl: String? = null,
    val authorId: String? = null,
    val authorName: String? = null,
    val isPublished: Boolean = true,
    val publishedAt: String? = null,
    val createdAt: String? = null,
    val viewCount: Int = 0,
    val commentCount: Int = 0,
)
