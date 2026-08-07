package com.forgecircle.core.domain.repository

/**
 * Repository for support tickets (reported issues).
 *
 * Maps to the `support_tickets` table in Supabase. Used by the admin
 * dashboard to display the "Reported Issues" stat.
 */
interface SupportRepository {

    /**
     * Get the count of open support tickets (status = 'open' or 'pending').
     * @return The count as an integer, or 0 on error.
     */
    suspend fun getOpenTicketCount(): Int
}
