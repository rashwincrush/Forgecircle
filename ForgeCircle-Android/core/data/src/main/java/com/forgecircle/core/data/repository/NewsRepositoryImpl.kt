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

    private fun mockNewsData(): List<NewsArticle> = listOf(
        NewsArticle(
            id = "a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11",
            title = "ForgeCircle Alumni Network Reaches 10,000 Members",
            slug = "forgecircle-alumni-network-reaches-10000-members",
            excerpt = "A milestone celebration for the growing community of alumni and mentors making an impact worldwide.",
            content = "The ForgeCircle alumni network has officially surpassed 10,000 members, connecting graduates across industries and continents. The milestone reflects the power of mentorship, networking, and shared opportunity.",
            imageUrl = "https://images.unsplash.com/photo-1522071820081-009f0129c71c?w=800",
            authorId = "debug-user-id",
            authorName = "Alumni Affairs Team",
            isPublished = true,
            publishedAt = "2026-07-20T10:00:00Z",
            createdAt = "2026-07-20T10:00:00Z",
            viewCount = 1240,
            commentCount = 18,
        ),
        NewsArticle(
            id = "b1ffcdaa-ad1c-5f09-cc7e-7ccace491b22",
            title = "Annual Tech Summit: Register Now",
            slug = "annual-tech-summit-register-now",
            excerpt = "Join alumni leaders for a day of keynotes, panels, and hands-on workshops covering AI, cloud, and product growth.",
            content = "The annual tech summit returns this fall with an all-star lineup of alumni speakers, hands-on workshops, and networking sessions. Registration is open to all members.",
            imageUrl = "https://images.unsplash.com/photo-1540575467063-178a50c2df87?w=800",
            authorId = "debug-user-id",
            authorName = "Events Committee",
            isPublished = true,
            publishedAt = "2026-07-19T09:00:00Z",
            createdAt = "2026-07-19T09:00:00Z",
            viewCount = 856,
            commentCount = 12,
        ),
        NewsArticle(
            id = "c200debb-be2d-601a-dd8f-8ddbdf5a2c33",
            title = "Career Spotlight: From Intern to CTO",
            slug = "career-spotlight-from-intern-to-cto",
            excerpt = "An inspiring journey from a summer internship to becoming the chief technology officer at a fast-growing startup.",
            content = "In this career spotlight, we follow the journey of a recent graduate who started as an intern and rose to CTO in just six years. Learn the skills, mentorship, and decisions that shaped the path.",
            imageUrl = "https://images.unsplash.com/photo-1556761175-5973dc0f32e7?w=800",
            authorId = "debug-user-id",
            authorName = "Career Development Office",
            isPublished = true,
            publishedAt = "2026-07-18T14:00:00Z",
            createdAt = "2026-07-18T14:00:00Z",
            viewCount = 2340,
            commentCount = 45,
        ),
        NewsArticle(
            id = "d311fccc-cf3e-712b-ee90-9eecef6b3d44",
            title = "New Mentorship Program Launch",
            slug = "new-mentorship-program-launch",
            excerpt = "The next cohort of the alumni mentorship program is now open for applications. Pair with industry leaders across the globe.",
            content = "Applications are open for the next mentorship cohort. Students and recent graduates can apply to be paired with experienced alumni in technology, finance, design, and more.",
            imageUrl = "https://images.unsplash.com/photo-1517486808906-6ca8b3f04846?w=800",
            authorId = "debug-user-id",
            authorName = "Mentorship Team",
            isPublished = true,
            publishedAt = "2026-07-17T11:00:00Z",
            createdAt = "2026-07-17T11:00:00Z",
            viewCount = 670,
            commentCount = 8,
        ),
        NewsArticle(
            id = "e422addd-df4e-823c-ff01-0ffd0e7c4e55",
            title = "Alumni Giving Campaign Exceeds Goal",
            slug = "alumni-giving-campaign-exceeds-goal",
            excerpt = "Thanks to generous contributions, this year's giving campaign surpassed its target and will fund new student scholarships.",
            content = "The annual alumni giving campaign raised more than its target, supporting scholarships, research grants, and community outreach programs. Thank you to everyone who contributed.",
            imageUrl = "https://images.unsplash.com/photo-1531545514256-b1400bc00f31?w=800",
            authorId = "debug-user-id",
            authorName = "Advancement Office",
            isPublished = true,
            publishedAt = "2026-07-16T08:30:00Z",
            createdAt = "2026-07-16T08:30:00Z",
            viewCount = 430,
            commentCount = 5,
        ),
        NewsArticle(
            id = "f533beee-ea5f-934d-aa12-1aae1f8d5f66",
            title = "Research Grant Opens for Climate Tech Projects",
            slug = "research-grant-opens-for-climate-tech-projects",
            excerpt = "Alumni-led startups and research groups can now apply for seed funding focused on climate and sustainability technology.",
            content = "A new research grant is available for alumni-led projects addressing climate change and sustainability. Applications are due by the end of the quarter.",
            imageUrl = "https://images.unsplash.com/photo-1466611653911-95081537e5b7?w=800",
            authorId = "debug-user-id",
            authorName = "Research Funding Board",
            isPublished = true,
            publishedAt = "2026-07-15T16:00:00Z",
            createdAt = "2026-07-15T16:00:00Z",
            viewCount = 590,
            commentCount = 11,
        ),
        NewsArticle(
            id = "a644bfff-ab6c-a45e-bb23-2bbe2a9e6a77",
            title = "Student Startup Wins Regional Pitch Competition",
            slug = "student-startup-wins-regional-pitch-competition",
            excerpt = "A team of current students and recent alumni took first place for their innovative health-tech platform.",
            content = "A student startup supported by the alumni incubator won first place at a regional pitch competition. The team will advance to the national finals later this year.",
            imageUrl = "https://images.unsplash.com/photo-1556761175-4bef96b823d8?w=800",
            authorId = "debug-user-id",
            authorName = "Innovation Hub",
            isPublished = true,
            publishedAt = "2026-07-14T13:00:00Z",
            createdAt = "2026-07-14T13:00:00Z",
            viewCount = 780,
            commentCount = 14,
        ),
        NewsArticle(
            id = "b755c000-bc7a-b56f-cc34-3ccd3b0f7c88",
            title = "Alumni Book Club: Summer Reading List",
            slug = "alumni-book-club-summer-reading-list",
            excerpt = "Discover this month's curated picks from alumni authors and thought leaders across business, fiction, and technology.",
            content = "The alumni book club has released its summer reading list, featuring books by alumni authors and recommendations from faculty and thought leaders.",
            imageUrl = "https://images.unsplash.com/photo-1495446815901-a7297e633e8d?w=800",
            authorId = "debug-user-id",
            authorName = "Community Team",
            isPublished = true,
            publishedAt = "2026-07-13T10:00:00Z",
            createdAt = "2026-07-13T10:00:00Z",
            viewCount = 320,
            commentCount = 7,
        ),
    )

    override suspend fun getNews(offset: Int, limit: Int): PaginatedResult<NewsArticle> {
        if (auth.currentUserOrNull() == null) {
            return PaginatedResult(mockNewsData(), mockNewsData().size, false)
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
            PaginatedResult(mockNewsData(), mockNewsData().size, false)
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
