package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.AdminRepository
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
 * Data-layer implementation of [AdminRepository] backed by Supabase.
 *
 * Uses the `profiles` table for user management and `admin_activity_logs`
 * for activity logs. Intended for admin/super_admin roles only.
 */
@Singleton
class AdminRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
) : AdminRepository {

    override fun getWorklist(): Flow<List<Profile>> {
        if (auth.currentUserOrNull() == null) {
            return flow { emit(mockAdminWorklistData()) }
        }
        return flow {
            try {
                val results = postgrest
                    .from("profiles")
                    .select {
                        filter {
                            eq("approval_status", "pending")
                        }
                        order("created_at", Order.ASCENDING)
                    }
                    .decodeList<Profile>()
                emit(results)
            } catch (e: Exception) {
                Timber.e(e, "Failed to load admin worklist")
                emit(mockAdminWorklistData())
            }
        }
    }

    override suspend fun getUsers(
        query: String?,
        role: String?,
        approvalStatus: String?,
        offset: Int,
        limit: Int,
    ): PaginatedResult<Profile> {
        if (auth.currentUserOrNull() == null) {
            val mock = mockAdminWorklistData()
            return PaginatedResult(mock, mock.size, false)
        }
        val trimmed = query?.trim().orEmpty()
        val likePattern = "%$trimmed%"
        return try {
            val results = postgrest
                .from("profiles")
                .select {
                    filter {
                        if (trimmed.isNotBlank()) {
                            or {
                                ilike("full_name", likePattern)
                                ilike("email", likePattern)
                            }
                        }
                        if (role != null) {
                            eq("role", role)
                        }
                        if (approvalStatus != null) {
                            eq("approval_status", approvalStatus)
                        }
                    }
                    order("created_at", Order.DESCENDING)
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
            Timber.e(e, "Failed to load users for admin")
            val mock = mockAdminWorklistData()
            PaginatedResult(mock, mock.size, false)
        }
    }

    override suspend fun getActivityLogs(offset: Int, limit: Int): List<Map<String, String>> {
        if (auth.currentUserOrNull() == null) {
            return mockAdminActivityLogsData()
        }
        return try {
            val rows = postgrest
                .from("admin_activity_logs")
                .select {
                    order("created_at", Order.DESCENDING)
                    range(offset.toLong()..(offset + limit - 1).toLong())
                }
                .decodeList<Map<String, String>>()
            rows
        } catch (e: Exception) {
            Timber.e(e, "Failed to load activity logs")
            mockAdminActivityLogsData()
        }
    }

    override suspend fun approveUser(userId: String): Profile? {
        return try {
            postgrest
                .from("profiles")
                .update({
                    set("approval_status", "approved")
                    set("approved_at", "now()")
                }) {
                    filter {
                        eq("id", userId)
                    }
                    select()
                }
                .decodeSingleOrNull<Profile>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to approve user")
            null
        }
    }

    override suspend fun rejectUser(userId: String): Boolean {
        return try {
            postgrest
                .from("profiles")
                .update({
                    set("approval_status", "rejected")
                }) {
                    filter {
                        eq("id", userId)
                    }
                }
            true
        } catch (e: Exception) {
            Timber.e(e, "Failed to reject user")
            false
        }
    }

    override suspend fun blockUser(userId: String): Profile? {
        return try {
            postgrest
                .from("profiles")
                .update({
                    set("approval_status", "blocked")
                }) {
                    filter {
                        eq("id", userId)
                    }
                    select()
                }
                .decodeSingleOrNull<Profile>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to block user")
            null
        }
    }

    private fun mockAdminWorklistData(): List<Profile> = listOf(
        Profile(
            id = "b1eebc99-9c0b-4ef8-bb6d-6bb9bd380b01",
            email = "priya.sharma@example.com",
            fullName = "Priya Sharma",
            firstName = "Priya",
            lastName = "Sharma",
            role = "student",
            department = "Computer Science",
            degreeProgram = "B.Tech Computer Science",
            expectedGraduationYear = 2025,
            approvalStatus = "pending",
            createdAt = "2024-06-01T09:00:00Z",
        ),
        Profile(
            id = "b2eebc99-9c0b-4ef8-bb6d-6bb9bd380b02",
            email = "rahul.verma@example.com",
            fullName = "Rahul Verma",
            firstName = "Rahul",
            lastName = "Verma",
            role = "alumni",
            department = "Electronics",
            degreeProgram = "B.Tech ECE",
            graduationYear = 2019,
            approvalStatus = "pending",
            createdAt = "2024-06-02T11:30:00Z",
        ),
        Profile(
            id = "b3eebc99-9c0b-4ef8-bb6d-6bb9bd380b03",
            email = "ananya.iyer@example.com",
            fullName = "Ananya Iyer",
            firstName = "Ananya",
            lastName = "Iyer",
            role = "student",
            department = "Mechanical",
            degreeProgram = "B.Tech Mechanical",
            expectedGraduationYear = 2026,
            approvalStatus = "pending",
            createdAt = "2024-06-03T14:15:00Z",
        ),
        Profile(
            id = "b4eebc99-9c0b-4ef8-bb6d-6bb9bd380b04",
            email = "karthik.nair@example.com",
            fullName = "Karthik Nair",
            firstName = "Karthik",
            lastName = "Nair",
            role = "employer",
            department = "Human Resources",
            currentCompany = "Infosys",
            currentJobTitle = "Talent Acquisition Lead",
            approvalStatus = "pending",
            createdAt = "2024-06-04T08:45:00Z",
        ),
        Profile(
            id = "b5eebc99-9c0b-4ef8-bb6d-6bb9bd380b05",
            email = "sneha.patel@example.com",
            fullName = "Sneha Patel",
            firstName = "Sneha",
            lastName = "Patel",
            role = "alumni",
            department = "Civil",
            degreeProgram = "B.Tech Civil",
            graduationYear = 2020,
            approvalStatus = "pending",
            createdAt = "2024-06-05T16:20:00Z",
        ),
        Profile(
            id = "b6eebc99-9c0b-4ef8-bb6d-6bb9bd380b06",
            email = "arjun.rao@example.com",
            fullName = "Arjun Rao",
            firstName = "Arjun",
            lastName = "Rao",
            role = "student",
            department = "Computer Science",
            degreeProgram = "B.Tech Computer Science",
            expectedGraduationYear = 2025,
            approvalStatus = "pending",
            createdAt = "2024-06-06T10:10:00Z",
        ),
        Profile(
            id = "b7eebc99-9c0b-4ef8-bb6d-6bb9bd380b07",
            email = "divya.menon@example.com",
            fullName = "Divya Menon",
            firstName = "Divya",
            lastName = "Menon",
            role = "alumni",
            department = "Data Science",
            degreeProgram = "M.Tech CSE",
            graduationYear = 2021,
            approvalStatus = "pending",
            createdAt = "2024-06-07T13:05:00Z",
        ),
        Profile(
            id = "b8eebc99-9c0b-4ef8-bb6d-6bb9bd380b08",
            email = "vikram.choudhary@example.com",
            fullName = "Vikram Choudhary",
            firstName = "Vikram",
            lastName = "Choudhary",
            role = "employer",
            department = "Engineering",
            currentCompany = "Flipkart",
            currentJobTitle = "Senior Engineering Manager",
            approvalStatus = "pending",
            createdAt = "2024-06-08T07:55:00Z",
        ),
    )

    private fun mockAdminActivityLogsData(): List<Map<String, String>> = listOf(
        mapOf(
            "action" to "approve",
            "target_user" to "rahul.verma@example.com",
            "performed_by" to "admin@forgecircle.dev",
            "created_at" to "2024-06-08T09:00:00Z",
        ),
        mapOf(
            "action" to "reject",
            "target_user" to "unknown@example.com",
            "performed_by" to "admin@forgecircle.dev",
            "created_at" to "2024-06-07T16:30:00Z",
        ),
        mapOf(
            "action" to "block",
            "target_user" to "spam.account@example.com",
            "performed_by" to "super_admin@forgecircle.dev",
            "created_at" to "2024-06-06T11:15:00Z",
        ),
    )
}
