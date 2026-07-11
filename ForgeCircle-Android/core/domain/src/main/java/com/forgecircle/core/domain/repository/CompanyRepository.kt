package com.forgecircle.core.domain.repository

import com.forgecircle.core.domain.model.Company
import com.forgecircle.core.domain.model.PaginatedResult
import kotlinx.coroutines.flow.Flow

/**
 * Repository for company profiles.
 */
interface CompanyRepository {

    /**
     * Get a paginated list of companies.
     * @param query Optional search term.
     * @param offset Pagination offset.
     * @param limit Maximum number of results.
     */
    suspend fun getCompanies(
        query: String? = null,
        offset: Int = 0,
        limit: Int = 20,
    ): PaginatedResult<Company>

    /** Get a reactive stream of companies. */
    fun getCompaniesStream(): Flow<List<Company>>

    /** Fetch a single company by ID. */
    suspend fun getCompany(id: String): Company?

    /**
     * Update a company profile (employer/admin only).
     * @return The updated [Company], or `null` on failure.
     */
    suspend fun updateCompany(id: String, updates: Map<String, Any?>): Company?
}
