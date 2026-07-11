package com.forgecircle.core.domain.model

/**
 * Generic paginated result wrapper used by repository methods that return
 * lists with cursor/offset pagination.
 *
 * @param items The list of items in the current page.
 * @param totalCount The total number of items available across all pages.
 * @param hasMore Whether more pages are available after this one.
 * @param nextOffset The offset to use for the next page, or `null` if there
 *   are no more pages.
 */
data class PaginatedResult<T>(
    val items: List<T>,
    val totalCount: Int,
    val hasMore: Boolean,
    val nextOffset: Int? = null,
)
