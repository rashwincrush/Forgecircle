package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.camelToSnakeCase
import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.data.model.ProfileBookmarkEntity
import com.forgecircle.core.domain.model.Connection
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.DirectoryRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.status.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.rpc
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonObject
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [DirectoryRepository] backed by Supabase.
 *
 * Uses the `profiles` table for directory search, `connections` for
 * networking, and `profile_bookmarks` for saved alumni.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@Singleton
class DirectoryRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
) : DirectoryRepository {

    private fun mockDirectoryData(): List<Profile> = listOf(
        Profile(
            id = "a0b1c2d3-e4f5-6789-90ab-cdef12345678",
            email = "arjun.mehta@example.com",
            fullName = "Arjun Mehta",
            firstName = "Arjun",
            lastName = "Mehta",
            headline = "Software Engineer focused on distributed systems",
            bio = "Alumnus with 6 years of experience building scalable backend services.",
            role = "alumni",
            graduationYear = 2018,
            degreeProgram = "B.Tech Computer Science",
            department = "Computer Science",
            currentCompany = "Google",
            currentJobTitle = "Software Engineer",
            location = "Mountain View, CA",
            isMentor = true,
            mentorExpertiseAreas = listOf("System Design", "Backend Engineering"),
        ),
        Profile(
            id = "b1c2d3e4-f5a6-7890-01bc-def234567890",
            email = "priya.sharma@example.com",
            fullName = "Priya Sharma",
            firstName = "Priya",
            lastName = "Sharma",
            headline = "Product Manager driving fintech innovation",
            bio = "MBA graduate passionate about payments and user-centric products.",
            role = "alumni",
            graduationYear = 2016,
            degreeProgram = "MBA",
            department = "Business Administration",
            currentCompany = "Stripe",
            currentJobTitle = "Product Manager",
            location = "San Francisco, CA",
            isMentor = true,
            mentorExpertiseAreas = listOf("Product Management", "Fintech"),
        ),
        Profile(
            id = "c2d3e4f5-a6b7-8901-23cd-ef3456789012",
            email = "rohan.verma@example.com",
            fullName = "Rohan Verma",
            firstName = "Rohan",
            lastName = "Verma",
            headline = "Data Scientist turning data into decisions",
            bio = "Specializes in machine learning, forecasting, and experimentation.",
            role = "alumni",
            graduationYear = 2019,
            degreeProgram = "M.S. Data Science",
            department = "Data Science",
            currentCompany = "Microsoft",
            currentJobTitle = "Data Scientist",
            location = "Seattle, WA",
        ),
        Profile(
            id = "d3e4f5a6-b7c8-9012-34de-f45678901234",
            email = "sanya.iyer@example.com",
            fullName = "Sanya Iyer",
            firstName = "Sanya",
            lastName = "Iyer",
            headline = "UX Designer crafting intuitive mobile experiences",
            bio = "Advocate for accessible design and design systems.",
            role = "alumni",
            graduationYear = 2017,
            degreeProgram = "B.Des Interaction Design",
            department = "Design",
            currentCompany = "Apple",
            currentJobTitle = "UX Designer",
            location = "Cupertino, CA",
        ),
        Profile(
            id = "e4f5a6b7-c8d9-0123-45ef-567890123456",
            email = "karthik.nair@example.com",
            fullName = "Karthik Nair",
            firstName = "Karthik",
            lastName = "Nair",
            headline = "DevOps Lead automating cloud infrastructure",
            bio = "Cloud architect with deep expertise in AWS and Kubernetes.",
            role = "alumni",
            graduationYear = 2015,
            degreeProgram = "B.Tech Information Technology",
            department = "Information Technology",
            currentCompany = "Amazon Web Services",
            currentJobTitle = "DevOps Lead",
            location = "Austin, TX",
        ),
        Profile(
            id = "f5a6b7c8-d9e0-1234-56f0-678901234567",
            email = "ananya.gupta@example.com",
            fullName = "Ananya Gupta",
            firstName = "Ananya",
            lastName = "Gupta",
            headline = "Marketing Director scaling B2B SaaS growth",
            bio = "Experienced in demand generation, brand strategy, and analytics.",
            role = "alumni",
            graduationYear = 2014,
            degreeProgram = "MBA Marketing",
            department = "Marketing",
            currentCompany = "HubSpot",
            currentJobTitle = "Marketing Director",
            location = "Boston, MA",
        ),
        Profile(
            id = "a6b7c8d9-e0f1-2345-6701-789012345678",
            email = "vikram.rao@example.com",
            fullName = "Vikram Rao",
            firstName = "Vikram",
            lastName = "Rao",
            headline = "Mechanical Engineer building the future of mobility",
            bio = "Tesla alumnus passionate about sustainable transportation.",
            role = "alumni",
            graduationYear = 2012,
            degreeProgram = "B.Tech Mechanical Engineering",
            department = "Mechanical Engineering",
            currentCompany = "Tesla",
            currentJobTitle = "Mechanical Engineer",
            location = "Palo Alto, CA",
        ),
        Profile(
            id = "b7c8d9e0-f1a2-3456-7812-890123456789",
            email = "neha.patel@example.com",
            fullName = "Neha Patel",
            firstName = "Neha",
            lastName = "Patel",
            headline = "Backend Engineer powering e-commerce platforms",
            bio = "Enjoys solving hard problems in payments and inventory systems.",
            role = "alumni",
            graduationYear = 2020,
            degreeProgram = "B.S. Software Engineering",
            department = "Software Engineering",
            currentCompany = "Shopify",
            currentJobTitle = "Backend Engineer",
            location = "Toronto, ON",
            isMentor = true,
            mentorExpertiseAreas = listOf("Backend Engineering", "E-commerce"),
        ),
        Profile(
            id = "c8d9e0f1-a2b3-4567-8923-901234567890",
            email = "aditya.desai@example.com",
            fullName = "Aditya Desai",
            firstName = "Aditya",
            lastName = "Desai",
            headline = "Founder and investor in early-stage startups",
            bio = "Serial entrepreneur helping the next generation of founders.",
            role = "alumni",
            graduationYear = 2013,
            degreeProgram = "BBA",
            department = "Business Administration",
            currentCompany = "Acme Ventures",
            currentJobTitle = "Founder",
            location = "Mumbai, India",
            isMentor = true,
            mentorExpertiseAreas = listOf("Startups", "Fundraising"),
        ),
        Profile(
            id = "d9e0f1a2-b3c4-5678-9034-012345678901",
            email = "ishita.khan@example.com",
            fullName = "Ishita Khan",
            firstName = "Ishita",
            lastName = "Khan",
            headline = "Research Scientist pushing the boundaries of AI",
            bio = "Focused on reinforcement learning and large language models.",
            role = "alumni",
            graduationYear = 2021,
            degreeProgram = "M.S. Artificial Intelligence",
            department = "Computer Science",
            currentCompany = "DeepMind",
            currentJobTitle = "Research Scientist",
            location = "London, UK",
        ),
    )

    override suspend fun searchDirectory(
        query: String,
        filters: Map<String, String>,
        offset: Int,
        limit: Int,
    ): PaginatedResult<Profile> {
        if (auth.currentUserOrNull() == null) return PaginatedResult(mockDirectoryData(), mockDirectoryData().size, false)
        val trimmed = query.trim()
        val likePattern = "%$trimmed%"
        return try {
            val results = postgrest
                .from("profiles")
                .select {
                    filter {
                        if (trimmed.isNotBlank()) {
                            or {
                                ilike("full_name", likePattern)
                                ilike("headline", likePattern)
                                ilike("current_company", likePattern)
                                ilike("current_job_title", likePattern)
                            }
                        }
                        filters.forEach { (key, value) ->
                            if (value.isBlank()) return@forEach
                            val column = key.camelToSnakeCase()
                            when (key.lowercase()) {
                                "graduationyear", "expectedgraduationyear" -> {
                                    value.toIntOrNull()?.let { eq(column, it) }
                                }
                                "department", "location" -> ilike(column, "%$value%")
                                "ismentor", "isavailableformentorship", "isactive", "isverified" -> {
                                    value.toBooleanStrictOrNull()?.let { eq(column, it) }
                                }
                                else -> eq(column, value)
                            }
                        }
                    }
                    range(offset.toLong()..(offset + limit - 1).toLong())
                }
                .decodeList<Profile>()

            PaginatedResult(
                items = results,
                totalCount = results.size,
                hasMore = results.size == limit,
                nextOffset = if (results.size == limit) offset + limit else null,
            )
        } catch (e: Exception) {
            Timber.e(e, "Failed to search directory")
            PaginatedResult(mockDirectoryData(), mockDirectoryData().size, false)
        }
    }

    override suspend fun getConnectionStatus(userId: String): Connection? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            postgrest
                .from("connections")
                .select {
                    filter {
                        or {
                            and {
                                eq("requester_id", currentUserId)
                                eq("recipient_id", userId)
                            }
                            and {
                                eq("requester_id", userId)
                                eq("recipient_id", currentUserId)
                            }
                        }
                    }
                }
                .decodeSingleOrNull<Connection>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load connection status")
            null
        }
    }

    override suspend fun sendConnection(userId: String): Connection? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val body = JsonObject(
                mapOf(
                    "requester_id" to currentUserId.toJsonElement(),
                    "recipient_id" to userId.toJsonElement(),
                    "status" to "pending".toJsonElement(),
                ),
            )
            postgrest
                .from("connections")
                .insert(body) {
                    select()
                }
                .decodeSingleOrNull<Connection>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to send connection")
            null
        }
    }

    override suspend fun acceptConnection(connectionId: String): Connection? {
        return try {
            postgrest
                .from("connections")
                .update(
                    {
                        set("status", "accepted")
                    },
                ) {
                    select()
                    filter {
                        eq("id", connectionId)
                    }
                }
                .decodeSingleOrNull<Connection>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to accept connection")
            null
        }
    }

    override fun getConnections(): Flow<List<Connection>> =
        auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(emptyList()) }
            } else {
                flow {
                    try {
                        val connections = postgrest
                            .from("connections")
                            .select {
                                filter {
                                    or {
                                        eq("requester_id", userId)
                                        eq("recipient_id", userId)
                                    }
                                }
                            }
                            .decodeList<Connection>()
                        emit(connections)
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to load connections")
                        emit(emptyList())
                    }
                }
            }
        }

    override suspend fun requestMentorship(
        mentorId: String,
        message: String,
        goals: String,
    ): Result<String> = runCatching {
        postgrest.rpc(
            "mentorship_request_create",
            MentorshipRequestCreateParams(mentorId, message, goals),
        ).decodeAs<String>()
    }.onFailure { Timber.e(it, "Failed to request mentorship") }

    @Serializable
    private data class MentorshipRequestCreateParams(
        val p_mentor_id: String,
        val p_message: String,
        val p_goals: String,
    )

    override fun getBookmarks(): Flow<List<Profile>> =
        auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(emptyList()) }
            } else {
                flow {
                    try {
                        val bookmarks = postgrest
                            .from("profile_bookmarks")
                            .select {
                                filter {
                                    eq("user_id", userId)
                                }
                            }
                            .decodeList<ProfileBookmarkEntity>()

                        val profileIds = bookmarks.map { it.profileId }.distinct()
                        if (profileIds.isEmpty()) {
                            emit(emptyList())
                            return@flow
                        }

                        val profiles = postgrest
                            .from("profiles")
                            .select {
                                filter {
                                    isIn("id", profileIds)
                                }
                            }
                            .decodeList<Profile>()
                        emit(profiles)
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to load bookmarks")
                        emit(emptyList())
                    }
                }
            }
        }
}
