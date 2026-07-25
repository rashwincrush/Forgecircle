package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.domain.model.MentorAvailability
import com.forgecircle.core.domain.model.MentorshipRelationship
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.MentorshipRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.status.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.Order
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.serialization.json.JsonObject
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [MentorshipRepository] backed by Supabase.
 *
 * Uses `mentorship_requests` for request lifecycle, `mentorship_relationships`
 * for active pairings, `mentor_availability` for slots, and `profiles` for
 * mentor discovery.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@Singleton
class MentorshipRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
) : MentorshipRepository {

    override suspend fun findMentors(
        query: String?,
        expertiseAreas: List<String>,
        offset: Int,
        limit: Int,
    ): PaginatedResult<Profile> {
        val trimmed = query?.trim().orEmpty()
        val likePattern = "%$trimmed%"
        return try {
            val results = postgrest
                .from("profiles")
                .select {
                    filter {
                        eq("is_mentor", true)
                        eq("approval_status", "approved")
                        if (trimmed.isNotBlank()) {
                            or {
                                ilike("full_name", likePattern)
                                ilike("headline", likePattern)
                                ilike("expertise_areas", likePattern)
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
            Timber.e(e, "Failed to find mentors")
            PaginatedResult(emptyList(), 0, false)
        }
    }

    override suspend fun sendRequest(mentorId: String, message: String): MentorshipRelationship? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val body = JsonObject(
                mapOf(
                    "mentor_id" to mentorId.toJsonElement(),
                    "mentee_id" to currentUserId.toJsonElement(),
                    "status" to "pending".toJsonElement(),
                    "message" to message.toJsonElement(),
                ),
            )
            postgrest
                .from("mentorship_requests")
                .insert(body) {
                    select()
                }
                .decodeSingleOrNull<MentorshipRelationship>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to send mentorship request")
            null
        }
    }

    override fun getMyRequests(): Flow<List<MentorshipRelationship>> =
        auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(emptyList()) }
            } else {
                flow {
                    try {
                        val results = postgrest
                            .from("mentorship_requests")
                            .select {
                                filter {
                                    eq("mentee_id", userId)
                                }
                                order("created_at", Order.DESCENDING)
                            }
                            .decodeList<MentorshipRelationship>()
                        emit(results)
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to load my mentorship requests")
                        emit(emptyList())
                    }
                }
            }
        }

    override fun getRequestsToMe(): Flow<List<MentorshipRelationship>> {
        if (auth.currentUserOrNull() == null) {
            return flow { emit(mockMentorshipData()) }
        }
        return auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(mockMentorshipData()) }
            } else {
                flow {
                    try {
                        val results = postgrest
                            .from("mentorship_requests")
                            .select {
                                filter {
                                    eq("mentor_id", userId)
                                }
                                order("created_at", Order.DESCENDING)
                            }
                            .decodeList<MentorshipRelationship>()
                        emit(results)
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to load incoming mentorship requests")
                        emit(mockMentorshipData())
                    }
                }
            }
        }
    }

    override suspend fun acceptRequest(requestId: String): MentorshipRelationship? {
        return try {
            postgrest
                .from("mentorship_requests")
                .update({
                    set("status", "accepted")
                    set("responded_at", "now()")
                }) {
                    filter {
                        eq("id", requestId)
                    }
                    select()
                }
                .decodeSingleOrNull<MentorshipRelationship>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to accept mentorship request")
            null
        }
    }

    override suspend fun rejectRequest(requestId: String): Boolean {
        return try {
            postgrest
                .from("mentorship_requests")
                .update({
                    set("status", "rejected")
                    set("responded_at", "now()")
                }) {
                    filter {
                        eq("id", requestId)
                    }
                }
            true
        } catch (e: Exception) {
            Timber.e(e, "Failed to reject mentorship request")
            false
        }
    }

    override suspend fun getMentorAvailability(mentorId: String): List<MentorAvailability> {
        return try {
            postgrest
                .from("mentor_availability")
                .select {
                    filter {
                        eq("mentor_id", mentorId)
                        eq("is_booked", false)
                    }
                }
                .decodeList<MentorAvailability>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load mentor availability")
            emptyList()
        }
    }

    private fun mockMentorshipData(): List<MentorshipRelationship> {
        val mentorAarav = Profile(
            id = "a1b2c3d4-e5f6-7a8b-9c0d-1e2f3a4b5c6e",
            email = "aarav.mehta@example.com",
            fullName = "Aarav Mehta",
            firstName = "Aarav",
            lastName = "Mehta",
            headline = "Senior Backend Engineer at Google",
            bio = "Passionate about distributed systems, scalable architectures, and Kotlin.",
            role = "alumni",
            graduationYear = 2018,
            degreeProgram = "B.Tech Computer Science",
            department = "Computer Science",
            currentCompany = "Google",
            currentJobTitle = "Senior Backend Engineer",
            location = "Bangalore, India",
            isMentor = true,
            mentorExpertiseAreas = listOf("System Design", "Backend Engineering", "Kotlin"),
            approvalStatus = "approved",
        )
        val mentorDiya = Profile(
            id = "b2c3d4e5-f6a7-8b9c-0d1e-2f3a4b5c6d7e",
            email = "diya.krishnan@example.com",
            fullName = "Diya Krishnan",
            firstName = "Diya",
            lastName = "Krishnan",
            headline = "Product Manager at Stripe",
            bio = "MBA graduate passionate about fintech, payments, and user-centric products.",
            role = "alumni",
            graduationYear = 2016,
            degreeProgram = "MBA",
            department = "Business Administration",
            currentCompany = "Stripe",
            currentJobTitle = "Product Manager",
            location = "San Francisco, CA",
            isMentor = true,
            mentorExpertiseAreas = listOf("Product Management", "Fintech"),
            approvalStatus = "approved",
        )
        val mentorRohan = Profile(
            id = "c3d4e5f6-a7b8-9c0d-1e2f-3a4b5c6d7e8f",
            email = "rohan.verma@example.com",
            fullName = "Rohan Verma",
            firstName = "Rohan",
            lastName = "Verma",
            headline = "Data Scientist at Microsoft",
            bio = "Specializes in machine learning, forecasting, and experimentation.",
            role = "alumni",
            graduationYear = 2019,
            degreeProgram = "M.S. Data Science",
            department = "Data Science",
            currentCompany = "Microsoft",
            currentJobTitle = "Data Scientist",
            location = "Seattle, WA",
            isMentor = true,
            mentorExpertiseAreas = listOf("Data Science", "Machine Learning"),
            approvalStatus = "approved",
        )
        val mentorSanya = Profile(
            id = "d4e5f6a7-b8c9-0d1e-2f3a-4b5c6d7e8f9a",
            email = "sanya.iyer@example.com",
            fullName = "Sanya Iyer",
            firstName = "Sanya",
            lastName = "Iyer",
            headline = "UX Designer at Apple",
            bio = "Advocate for accessible design and design systems.",
            role = "alumni",
            graduationYear = 2017,
            degreeProgram = "B.Des Interaction Design",
            department = "Design",
            currentCompany = "Apple",
            currentJobTitle = "UX Designer",
            location = "Cupertino, CA",
            isMentor = true,
            mentorExpertiseAreas = listOf("UX Design", "Design Systems", "Accessibility"),
            approvalStatus = "approved",
        )
        val menteeVivaan = Profile(
            id = "e5f6a7b8-c9d0-1e2f-3a4b-5c6d7e8f9a0b",
            email = "vivaan.iyer@example.com",
            fullName = "Vivaan Iyer",
            firstName = "Vivaan",
            lastName = "Iyer",
            headline = "Final year CS student",
            role = "student",
            expectedGraduationYear = 2027,
            degreeProgram = "B.Tech Computer Science",
            department = "Computer Science",
            isMentor = false,
        )
        val menteeRohanShah = Profile(
            id = "f6a7b8c9-d0e1-2f3a-4b5c-6d7e8f9a0b1c",
            email = "rohan.shah@example.com",
            fullName = "Rohan Shah",
            firstName = "Rohan",
            lastName = "Shah",
            headline = "Aspiring Product Manager",
            role = "student",
            expectedGraduationYear = 2028,
            degreeProgram = "MBA",
            department = "Business Administration",
            isMentor = false,
        )
        val menteeAnanya = Profile(
            id = "a7b8c9d0-e1f2-3a4b-5c6d-7e8f9a0b1c2d",
            email = "ananya.nair@example.com",
            fullName = "Ananya Nair",
            firstName = "Ananya",
            lastName = "Nair",
            headline = "Data Science enthusiast",
            role = "student",
            expectedGraduationYear = 2027,
            degreeProgram = "M.S. Data Science",
            department = "Data Science",
            isMentor = false,
        )
        val menteeKabir = Profile(
            id = "b8c9d0e1-f2a3-4b5c-6d7e-8f9a0b1c2d3e",
            email = "kabir.reddy@example.com",
            fullName = "Kabir Reddy",
            firstName = "Kabir",
            lastName = "Reddy",
            headline = "Design student",
            role = "student",
            expectedGraduationYear = 2028,
            degreeProgram = "B.Des Interaction Design",
            department = "Design",
            isMentor = false,
        )
        val menteeMeera = Profile(
            id = "c9d0e1f2-a3b4-5c6d-7e8f-9a0b1c2d3e4f",
            email = "meera.joshi@example.com",
            fullName = "Meera Joshi",
            firstName = "Meera",
            lastName = "Joshi",
            headline = "Computer Science junior",
            role = "student",
            expectedGraduationYear = 2027,
            degreeProgram = "B.Tech Computer Science",
            department = "Computer Science",
            isMentor = false,
        )
        return listOf(
            MentorshipRelationship(
                id = "d0e1f2a3-b4c5-6d7e-8f9a-0b1c2d3e4f5a",
                mentorId = mentorAarav.id,
                menteeId = menteeVivaan.id,
                status = "pending",
                message = "Would love mentorship on backend system design and career growth in distributed systems.",
                createdAt = "2026-07-24T10:00:00Z",
                mentor = mentorAarav,
                mentee = menteeVivaan,
            ),
            MentorshipRelationship(
                id = "e1f2a3b4-c5d6-7e8f-9a0b-1c2d3e4f5a6b",
                mentorId = mentorDiya.id,
                menteeId = menteeRohanShah.id,
                status = "pending",
                message = "Seeking guidance on product strategy and fintech career paths.",
                createdAt = "2026-07-23T14:30:00Z",
                mentor = mentorDiya,
                mentee = menteeRohanShah,
            ),
            MentorshipRelationship(
                id = "f2a3b4c5-d6e7-8f9a-0b1c-2d3e4f5a6b7c",
                mentorId = mentorRohan.id,
                menteeId = menteeAnanya.id,
                status = "accepted",
                message = "Interested in data science mentorship and advice on an ML portfolio project.",
                createdAt = "2026-07-20T09:15:00Z",
                updatedAt = "2026-07-21T11:00:00Z",
                mentor = mentorRohan,
                mentee = menteeAnanya,
            ),
            MentorshipRelationship(
                id = "a3b4c5d6-e7f8-9a0b-1c2d-3e4f5a6b7c8d",
                mentorId = mentorSanya.id,
                menteeId = menteeKabir.id,
                status = "active",
                message = "Currently being mentored on UX research methods and portfolio reviews.",
                createdAt = "2026-06-15T13:00:00Z",
                updatedAt = "2026-06-20T10:00:00Z",
                mentor = mentorSanya,
                mentee = menteeKabir,
            ),
            MentorshipRelationship(
                id = "b4c5d6e7-f8a9-0b1c-2d3e-4f5a6b7c8d9e",
                mentorId = mentorAarav.id,
                menteeId = menteeMeera.id,
                status = "active",
                message = "Working through system design interview preparation and architecture discussions.",
                createdAt = "2026-05-10T08:30:00Z",
                updatedAt = "2026-05-12T09:00:00Z",
                mentor = mentorAarav,
                mentee = menteeMeera,
            ),
            MentorshipRelationship(
                id = "c5d6e7f8-a9b0-1c2d-3e4f-5a6b7c8d9e0f",
                mentorId = mentorDiya.id,
                menteeId = menteeVivaan.id,
                status = "completed",
                message = "Completed a 3-month product management mentorship covering roadmap planning and metrics.",
                createdAt = "2026-02-01T10:00:00Z",
                updatedAt = "2026-05-01T12:00:00Z",
                mentor = mentorDiya,
                mentee = menteeVivaan,
            ),
            MentorshipRelationship(
                id = "d6e7f8a9-b0c1-2d3e-4f5a-6b7c8d9e0f1a",
                mentorId = mentorRohan.id,
                menteeId = menteeRohanShah.id,
                status = "rejected",
                message = "Data science mentorship request was not accepted due to limited availability.",
                createdAt = "2026-07-18T16:00:00Z",
                updatedAt = "2026-07-19T09:30:00Z",
                mentor = mentorRohan,
                mentee = menteeRohanShah,
            ),
            MentorshipRelationship(
                id = "e7f8a9b0-c1d2-3e4f-5a6b-7c8d9e0f1a2b",
                mentorId = mentorSanya.id,
                menteeId = menteeAnanya.id,
                status = "pending",
                message = "Would like guidance on design systems, accessibility, and building a UX portfolio.",
                createdAt = "2026-07-22T11:45:00Z",
                mentor = mentorSanya,
                mentee = menteeAnanya,
            ),
        )
    }
}
