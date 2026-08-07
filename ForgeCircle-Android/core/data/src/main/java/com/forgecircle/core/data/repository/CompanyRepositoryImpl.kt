package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.domain.model.Company
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.repository.CompanyRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.Order
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
import kotlinx.serialization.json.JsonObject
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [CompanyRepository] backed by Supabase.
 *
 * Uses the `companies` table for employer company profiles.
 */
@Singleton
class CompanyRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
) : CompanyRepository {

    override suspend fun getCompanies(
        query: String?,
        offset: Int,
        limit: Int,
    ): PaginatedResult<Company> {
        if (auth.currentUserOrNull() == null) {
            return PaginatedResult(emptyList(), 0, false)
        }
        val trimmed = query?.trim().orEmpty()
        val likePattern = "%$trimmed%"
        return try {
            val results = postgrest
                .from("companies")
                .select {
                    filter {
                        eq("is_deleted", false)
                        eq("is_public", true)
                        if (trimmed.isNotBlank()) {
                            or {
                                ilike("name", likePattern)
                                ilike("industry", likePattern)
                                ilike("location", likePattern)
                            }
                        }
                    }
                    order("created_at", Order.DESCENDING)
                    range(offset.toLong()..(offset + limit - 1).toLong())
                }
                .decodeList<Company>()

            PaginatedResult(
                items = results,
                totalCount = results.size,
                hasMore = results.size == limit,
                nextOffset = if (results.size == limit) offset + limit else null,
            )
        } catch (e: Exception) {
            Timber.e(e, "Failed to load companies")
            PaginatedResult(emptyList(), 0, false)
        }
    }

    override fun getCompaniesStream(): Flow<List<Company>> = flow {
        try {
            val results = postgrest
                .from("companies")
                .select {
                    filter {
                        eq("is_deleted", false)
                        eq("is_public", true)
                    }
                    order("created_at", Order.DESCENDING)
                }
                .decodeList<Company>()
            emit(results)
        } catch (e: Exception) {
            Timber.e(e, "Failed to load companies stream")
            emit(emptyList())
        }
    }

    override suspend fun getCompany(id: String): Company? {
        return try {
            postgrest
                .from("companies")
                .select {
                    filter {
                        eq("id", id)
                    }
                }
                .decodeSingleOrNull<Company>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load company")
            null
        }
    }

    override suspend fun updateCompany(id: String, updates: Map<String, Any?>): Company? {
        return try {
            val jsonFields = updates.entries.associate { (k, v) ->
                k to v.toJsonElement()
            }
            postgrest
                .from("companies")
                .update(JsonObject(jsonFields)) {
                    filter {
                        eq("id", id)
                    }
                    select()
                }
                .decodeSingleOrNull<Company>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to update company")
            null
        }
    }
}
