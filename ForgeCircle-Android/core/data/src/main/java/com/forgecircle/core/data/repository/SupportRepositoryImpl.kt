package com.forgecircle.core.data.repository

import com.forgecircle.core.domain.repository.SupportRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.filter.FilterOperation
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [SupportRepository] backed by Supabase.
 *
 * Uses the `support_tickets` table to count open/pending tickets.
 */
@Singleton
class SupportRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
) : SupportRepository {

    override suspend fun getOpenTicketCount(): Int {
        if (auth.currentUserOrNull() == null) return 0
        return try {
            val tickets = postgrest
                .from("support_tickets")
                .select {
                    filter {
                        or {
                            eq("status", "open")
                            eq("status", "pending")
                        }
                    }
                }
                .decodeList<Map<String, Any?>>()
            tickets.size
        } catch (e: Exception) {
            Timber.w(e, "Failed to fetch open support ticket count")
            0
        }
    }
}
