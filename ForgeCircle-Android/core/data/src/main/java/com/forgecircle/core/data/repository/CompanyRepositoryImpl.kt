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

    private fun mockCompaniesData(): List<Company> = listOf(
        Company(
            id = "550e8400-e29b-41d4-a716-446655440000",
            name = "ForgeCircle Technologies",
            description = "Building the next-generation alumni engagement platform connecting graduates, mentors, and employers.",
            logoUrl = "https://images.unsplash.com/photo-1560179707-f14e90ef3623?w=400",
            website = "https://forgecircle.io",
            industry = "Internet & Software",
            size = "50-200",
            location = "Bangalore, India",
            linkedinUrl = "https://linkedin.com/company/forgecircle",
            createdBy = "debug-user-id",
            createdAt = "2026-07-20T10:00:00Z",
        ),
        Company(
            id = "6ba7b810-9dad-11d1-80b4-00c04fd430c8",
            name = "Acme Innovations",
            description = "Product studio focused on mobile-first SaaS tools for growing teams.",
            logoUrl = "https://images.unsplash.com/photo-1557683316-973673baf926?w=400",
            website = "https://acme.example.com",
            industry = "Technology",
            size = "10-50",
            location = "San Francisco, USA",
            linkedinUrl = "https://linkedin.com/company/acme-innovations",
            createdBy = "debug-user-id",
            createdAt = "2026-07-19T10:00:00Z",
        ),
        Company(
            id = "6ba7b811-9dad-11d1-80b4-00c04fd430c8",
            name = "Horizon Biotech",
            description = "Clinical-stage biotechnology company developing precision therapeutics.",
            logoUrl = "https://images.unsplash.com/photo-1579165466949-3180a3d056d5?w=400",
            website = "https://horizonbiotech.example.com",
            industry = "Healthcare & Biotech",
            size = "200-1000",
            location = "Boston, USA",
            linkedinUrl = "https://linkedin.com/company/horizon-biotech",
            createdBy = "debug-user-id",
            createdAt = "2026-07-18T10:00:00Z",
        ),
        Company(
            id = "6ba7b812-9dad-11d1-80b4-00c04fd430c8",
            name = "Summit Finance",
            description = "Global wealth management and advisory services for institutional investors.",
            logoUrl = "https://images.unsplash.com/photo-1551288049-bebda4e38f71?w=400",
            website = "https://summitfinance.example.com",
            industry = "Financial Services",
            size = "1000+",
            location = "New York, USA",
            linkedinUrl = "https://linkedin.com/company/summit-finance",
            createdBy = "debug-user-id",
            createdAt = "2026-07-17T10:00:00Z",
        ),
        Company(
            id = "6ba7b813-9dad-11d1-80b4-00c04fd430c8",
            name = "Terra Energy",
            description = "Renewable energy developer building solar and wind infrastructure worldwide.",
            logoUrl = "https://images.unsplash.com/photo-1509391366360-2e959784a276?w=400",
            website = "https://terraenergy.example.com",
            industry = "Energy & Utilities",
            size = "500-1000",
            location = "Houston, USA",
            linkedinUrl = "https://linkedin.com/company/terra-energy",
            createdBy = "debug-user-id",
            createdAt = "2026-07-16T10:00:00Z",
        ),
        Company(
            id = "6ba7b814-9dad-11d1-80b4-00c04fd430c8",
            name = "Pixelcraft Studios",
            description = "Award-winning animation and game studio crafting immersive stories.",
            logoUrl = "https://images.unsplash.com/photo-1550745165-9bc0b252726f?w=400",
            website = "https://pixelcraft.example.com",
            industry = "Media & Entertainment",
            size = "20-100",
            location = "Los Angeles, USA",
            linkedinUrl = "https://linkedin.com/company/pixelcraft-studios",
            createdBy = "debug-user-id",
            createdAt = "2026-07-15T10:00:00Z",
        ),
        Company(
            id = "6ba7b815-9dad-11d1-80b4-00c04fd430c8",
            name = "Greenleaf Agriculture",
            description = "Sustainable agriculture and food supply solutions for regional markets.",
            logoUrl = "https://images.unsplash.com/photo-1500937386664-56d1dfef3854?w=400",
            website = "https://greenleaf.example.com",
            industry = "Agriculture & Food",
            size = "50-200",
            location = "Chicago, USA",
            linkedinUrl = "https://linkedin.com/company/greenleaf-agriculture",
            createdBy = "debug-user-id",
            createdAt = "2026-07-14T10:00:00Z",
        ),
        Company(
            id = "6ba7b816-9dad-11d1-80b4-00c04fd430c8",
            name = "Stellar Consulting",
            description = "Strategy and operations consulting for Fortune 500 and scaling startups.",
            logoUrl = "https://images.unsplash.com/photo-1454165804606-c3d57bc86b40?w=400",
            website = "https://stellarconsulting.example.com",
            industry = "Consulting",
            size = "100-500",
            location = "London, UK",
            linkedinUrl = "https://linkedin.com/company/stellar-consulting",
            createdBy = "debug-user-id",
            createdAt = "2026-07-13T10:00:00Z",
        ),
    )

    override suspend fun getCompanies(
        query: String?,
        offset: Int,
        limit: Int,
    ): PaginatedResult<Company> {
        if (auth.currentUserOrNull() == null) {
            return PaginatedResult(mockCompaniesData(), mockCompaniesData().size, false)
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
            PaginatedResult(mockCompaniesData(), mockCompaniesData().size, false)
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
