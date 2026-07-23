package com.forgecircle.core.common.constants

/**
 * Application-wide constants for ForgeCircle.
 *
 * Single source of truth for Supabase URLs, storage bucket names,
 * notification channels, and pagination defaults.
 */
object AppConstants {

    // ── Supabase ──────────────────────────────────────────────────────────
    // P1-SEC: URL now injected via BuildConfig (see app/build.gradle.kts)
    // No hardcoded fallback — callers must provide the URL via BuildConfig.
    // If BuildConfig is not available, the app should fail fast rather than
    // falling back to a production URL that could expose infrastructure.

    // OAuth deep-link redirect: forgecircle://auth-callback
    const val AUTH_REDIRECT_SCHEME = "forgecircle"
    const val AUTH_REDIRECT_HOST = "auth-callback"

    // ── Pagination & caching ──────────────────────────────────────────────
    const val PAGE_SIZE = 20
    const val CACHE_TIMEOUT_MINUTES = 5L
    const val DEBOUNCE_SEARCH_MS = 300L

    // ── Storage buckets ───────────────────────────────────────────────────
    const val BUCKET_AVATARS = "avatars"
    const val BUCKET_GROUP_AVATARS = "group_avatars"
    const val BUCKET_GROUP_POSTS = "group_posts"
    const val BUCKET_OFFER_LETTERS = "offer-letters"
    const val BUCKET_RESUMES = "resumes"

    // ── Notification channels ─────────────────────────────────────────────
    const val CHANNEL_GENERAL = "forgecircle_general"
    const val CHANNEL_MESSAGES = "forgecircle_messages"
    const val CHANNEL_JOBS = "forgecircle_jobs"
    const val CHANNEL_EVENTS = "forgecircle_events"
}
