package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.camelToSnakeCase
import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.database.dao.JobDao
import com.forgecircle.core.database.entity.JobEntity
import com.forgecircle.core.domain.model.Job
import com.forgecircle.core.domain.model.JobApplication
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.repository.JobRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.status.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.Order
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.encodeToJsonElement
import kotlinx.serialization.json.jsonObject
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [JobRepository] backed by Supabase.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@Singleton
class JobRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
    private val jobDao: JobDao,
) : JobRepository {

    private val json = Json { ignoreUnknownKeys = true }

    private fun mockJobsData(): List<Job> = listOf(
        Job(
            id = "550e8400-e29b-41d4-a716-446655440000",
            title = "Senior Android Developer",
            company = "ForgeCircle",
            location = "Bangalore, India",
            jobType = "full-time",
            experienceLevel = "mid-senior",
            description = "Lead mobile development for our flagship Android app using Kotlin and Jetpack Compose.",
            requirements = "5+ years of Android experience, strong Kotlin skills, Compose UI, MVVM, and CI/CD.",
            salaryMin = 1_800_000,
            salaryMax = 2_800_000,
            skillsRequired = listOf("Kotlin", "Jetpack Compose", "MVVM", "Coroutines", "Room"),
            postedBy = "debug-user-id",
            isActive = true,
            applicationDeadline = "2026-08-31",
            createdAt = "2026-07-20T10:00:00Z",
            updatedAt = "2026-07-20T10:00:00Z",
        ),
        Job(
            id = "6ba7b810-9dad-11d1-80b4-00c04fd430c8",
            title = "Product Designer",
            company = "Acme Inc",
            location = "Remote",
            jobType = "full-time",
            experienceLevel = "mid-level",
            description = "Design intuitive user experiences and interfaces for web and mobile products.",
            requirements = "Portfolio demonstrating UX/UI work, Figma proficiency, and user research experience.",
            salaryMin = 1_200_000,
            salaryMax = 1_800_000,
            skillsRequired = listOf("Figma", "UI/UX", "Prototyping", "User Research"),
            postedBy = "debug-user-id",
            isActive = true,
            applicationDeadline = "2026-09-15",
            createdAt = "2026-07-19T10:00:00Z",
            updatedAt = "2026-07-19T10:00:00Z",
        ),
        Job(
            id = "6ba7b811-9dad-11d1-80b4-00c04fd430c8",
            title = "Backend Engineer",
            company = "TechCorp",
            location = "Hyderabad, India",
            jobType = "full-time",
            experienceLevel = "entry-level",
            description = "Build scalable REST and GraphQL APIs that power customer-facing applications.",
            requirements = "Strong understanding of data structures, APIs, and at least one backend language.",
            salaryMin = 600_000,
            salaryMax = 900_000,
            skillsRequired = listOf("Kotlin", "Spring Boot", "PostgreSQL", "REST"),
            postedBy = "debug-user-id",
            isActive = true,
            applicationDeadline = "2026-08-20",
            createdAt = "2026-07-18T10:00:00Z",
            updatedAt = "2026-07-18T10:00:00Z",
        ),
        Job(
            id = "6ba7b812-9dad-11d1-80b4-00c04fd430c8",
            title = "Data Analyst",
            company = "DataWorks",
            location = "Pune, India",
            jobType = "full-time",
            experienceLevel = "entry-level",
            description = "Analyze business metrics, build dashboards, and deliver actionable insights.",
            requirements = "SQL proficiency, data visualization experience, and strong communication skills.",
            salaryMin = 500_000,
            salaryMax = 800_000,
            skillsRequired = listOf("SQL", "Python", "Tableau", "Excel"),
            postedBy = "debug-user-id",
            isActive = true,
            applicationDeadline = "2026-08-25",
            createdAt = "2026-07-17T10:00:00Z",
            updatedAt = "2026-07-17T10:00:00Z",
        ),
        Job(
            id = "6ba7b813-9dad-11d1-80b4-00c04fd430c8",
            title = "DevOps Engineer",
            company = "CloudNine",
            location = "Remote",
            jobType = "contract",
            experienceLevel = "senior",
            description = "Own CI/CD pipelines, cloud infrastructure, and production reliability.",
            requirements = "Experience with AWS/GCP, Terraform, Docker, Kubernetes, and monitoring tools.",
            salaryMin = 2_500_000,
            salaryMax = 3_500_000,
            skillsRequired = listOf("AWS", "Terraform", "Docker", "Kubernetes", "CI/CD"),
            postedBy = "debug-user-id",
            isActive = true,
            applicationDeadline = "2026-09-01",
            createdAt = "2026-07-16T10:00:00Z",
            updatedAt = "2026-07-16T10:00:00Z",
        ),
        Job(
            id = "6ba7b814-9dad-11d1-80b4-00c04fd430c8",
            title = "Marketing Manager",
            company = "GrowthX",
            location = "Mumbai, India",
            jobType = "full-time",
            experienceLevel = "mid-level",
            description = "Drive go-to-market strategy, campaigns, and brand growth.",
            requirements = "3+ years in digital marketing, campaign analytics, and content strategy.",
            salaryMin = 1_000_000,
            salaryMax = 1_500_000,
            skillsRequired = listOf("SEO", "Content Strategy", "Analytics", "Campaign Management"),
            postedBy = "debug-user-id",
            isActive = true,
            applicationDeadline = "2026-08-28",
            createdAt = "2026-07-15T10:00:00Z",
            updatedAt = "2026-07-15T10:00:00Z",
        ),
        Job(
            id = "6ba7b815-9dad-11d1-80b4-00c04fd430c8",
            title = "HR Intern",
            company = "PeopleFirst",
            location = "Delhi, India",
            jobType = "internship",
            experienceLevel = "entry-level",
            description = "Support recruitment, onboarding, and employee engagement initiatives.",
            requirements = "Pursuing a degree in HR or business; strong interpersonal skills.",
            salaryMin = 150_000,
            salaryMax = 250_000,
            skillsRequired = listOf("Communication", "Recruitment", "MS Office"),
            postedBy = "debug-user-id",
            isActive = true,
            applicationDeadline = "2026-08-15",
            createdAt = "2026-07-14T10:00:00Z",
            updatedAt = "2026-07-14T10:00:00Z",
        ),
        Job(
            id = "6ba7b816-9dad-11d1-80b4-00c04fd430c8",
            title = "Full Stack Developer",
            company = "StartupHub",
            location = "Bangalore, India",
            jobType = "full-time",
            experienceLevel = "mid-level",
            description = "Ship end-to-end features across web and mobile stacks in a fast-paced startup.",
            requirements = "Experience with modern frontend frameworks, backend APIs, and databases.",
            salaryMin = 1_400_000,
            salaryMax = 2_200_000,
            skillsRequired = listOf("React", "Node.js", "TypeScript", "PostgreSQL"),
            postedBy = "debug-user-id",
            isActive = true,
            applicationDeadline = "2026-09-10",
            createdAt = "2026-07-13T10:00:00Z",
            updatedAt = "2026-07-13T10:00:00Z",
        ),
    )

    private fun JobEntity.toDomain(): Job = Job(
        id = id,
        title = title,
        description = null,
        requirements = null,
        company = company,
        companyId = null,
        location = location,
        jobType = jobType,
        salaryMin = null,
        salaryMax = null,
        salaryCurrency = "INR",
        experienceLevel = null,
        skillsRequired = emptyList(),
        postedBy = null,
        isActive = isActive,
        applicationDeadline = null,
        createdAt = createdAt.takeIf { it > 0 }?.let { java.time.Instant.ofEpochMilli(it).toString() },
        updatedAt = null,
    )

    private fun Job.toEntity(): JobEntity = JobEntity(
        id = id,
        title = title,
        company = company.orEmpty(),
        location = location,
        jobType = jobType.orEmpty(),
        isActive = isActive,
        createdAt = createdAt?.let { runCatching { java.time.Instant.parse(it).toEpochMilli() }.getOrDefault(0L) } ?: 0L,
        cachedAt = System.currentTimeMillis(),
    )

    private suspend fun fallbackJobs(): PaginatedResult<Job> {
        val cached = jobDao.getAll().map { it.toDomain() }
        return if (cached.isNotEmpty()) {
            PaginatedResult(cached, cached.size, false)
        } else {
            PaginatedResult(mockJobsData(), mockJobsData().size, false)
        }
    }

    private suspend fun cacheJobs(jobs: List<Job>) {
        try {
            jobDao.upsertAll(jobs.map { it.toEntity() })
        } catch (e: Exception) {
            Timber.e(e, "Failed to cache jobs")
        }
    }

    override suspend fun getJobs(
        query: String?,
        filters: Map<String, String>,
        offset: Int,
        limit: Int,
    ): PaginatedResult<Job> {
        if (auth.currentUserOrNull() == null) return fallbackJobs()

        val trimmed = query?.trim().orEmpty()
        val likePattern = "%$trimmed%"
        return try {
            val results = postgrest
                .from("jobs")
                .select {
                    filter {
                        eq("is_active", true)
                        if (trimmed.isNotBlank()) {
                            or {
                                ilike("title", likePattern)
                                ilike("company_name", likePattern)
                                ilike("description", likePattern)
                                ilike("requirements", likePattern)
                                ilike("location", likePattern)
                            }
                        }
                        filters.forEach { (key, value) ->
                            if (value.isBlank()) return@forEach
                            val column = key.toJobColumn()
                            when (key.lowercase()) {
                                "salarymin" -> value.toLongOrNull()?.let { gte("salary_min", it) }
                                "salarymax" -> value.toLongOrNull()?.let { lte("salary_max", it) }
                                "jobtype", "experiencelevel", "department", "industry", "location" ->
                                    if (key.lowercase() == "location" || key.lowercase() == "department") {
                                        ilike(column, "%$value%")
                                    } else {
                                        eq(column, value)
                                    }
                                else -> eq(column, value)
                            }
                        }
                    }
                    order("created_at", Order.DESCENDING)
                    range(offset.toLong()..(offset + limit - 1).toLong())
                }
                .decodeList<Job>()

            cacheJobs(results)
            PaginatedResult(
                items = results,
                totalCount = results.size,
                hasMore = results.size == limit,
                nextOffset = if (results.size == limit) offset + limit else null,
            )
        } catch (e: Exception) {
            Timber.e(e, "Failed to load jobs")
            fallbackJobs()
        }
    }

    override fun getJobsStream(): Flow<List<Job>> = flow {
        try {
            val results = postgrest
                .from("jobs")
                .select {
                    filter {
                        eq("is_active", true)
                    }
                    order("created_at", Order.DESCENDING)
                }
                .decodeList<Job>()
            emit(results)
        } catch (e: Exception) {
            Timber.e(e, "Failed to load jobs stream")
            emit(emptyList())
        }
    }

    override suspend fun getJob(id: String): Job? {
        return try {
            postgrest
                .from("jobs")
                .select {
                    filter {
                        eq("id", id)
                    }
                }
                .decodeSingleOrNull<Job>()
                ?.also { cacheJobs(listOf(it)) }
        } catch (e: Exception) {
            Timber.e(e, "Failed to load job")
            jobDao.getById(id)?.toDomain()
        }
    }

    override suspend fun createJob(job: Job): Job? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val jobToInsert = job.copy(
                id = "",
                postedBy = currentUserId,
                isActive = true,
            )
            val body = json
                .encodeToJsonElement(jobToInsert)
                .jsonObject
                .filterKeys { it != "id" && it != "created_at" && it != "updated_at" }
                .let { JsonObject(it) }

            postgrest
                .from("jobs")
                .insert(body) {
                    select()
                }
                .decodeSingleOrNull<Job>()
                ?.also { cacheJobs(listOf(it)) }
        } catch (e: Exception) {
            Timber.e(e, "Failed to create job")
            null
        }
    }

    override suspend fun updateJob(id: String, updates: Map<String, Any?>): Job? {
        return try {
            postgrest
                .from("jobs")
                .update(
                    {
                        updates.forEach { (key, value) ->
                            set(key.toJobColumn(), value.toJsonElement())
                        }
                    },
                ) {
                    select()
                    filter {
                        eq("id", id)
                    }
                }
                .decodeSingleOrNull<Job>()
                ?.also { cacheJobs(listOf(it)) }
        } catch (e: Exception) {
            Timber.e(e, "Failed to update job")
            null
        }
    }

    override suspend fun deleteJob(id: String): Boolean {
        return try {
            postgrest
                .from("jobs")
                .update(
                    {
                        set("is_active", false)
                    },
                ) {
                    filter {
                        eq("id", id)
                    }
                }
                .decodeSingleOrNull<Job>()
            try {
                jobDao.deleteById(id)
            } catch (e: Exception) {
                Timber.e(e, "Failed to delete cached job")
            }
            true
        } catch (e: Exception) {
            Timber.e(e, "Failed to delete job")
            false
        }
    }

    override suspend fun applyForJob(
        jobId: String,
        coverLetter: String?,
        resumeUrl: String?,
    ): JobApplication? {
        val currentUserId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val body = JsonObject(
                mapOf(
                    "job_id" to jobId.toJsonElement(),
                    "applicant_id" to currentUserId.toJsonElement(),
                    "status" to "pending".toJsonElement(),
                    "cover_letter" to coverLetter.toJsonElement(),
                    "resume_url" to resumeUrl.toJsonElement(),
                ),
            )
            postgrest
                .from("job_applications")
                .insert(body) {
                    select()
                }
                .decodeSingleOrNull<JobApplication>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to apply for job")
            null
        }
    }

    override fun getMyApplications(): Flow<List<JobApplication>> =
        auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(emptyList()) }
            } else {
                flow {
                    try {
                        val applications = postgrest
                            .from("job_applications")
                            .select {
                                filter {
                                    eq("applicant_id", userId)
                                }
                                order("created_at", Order.DESCENDING)
                            }
                            .decodeList<JobApplication>()
                        emit(applications)
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to load my applications")
                        emit(emptyList())
                    }
                }
            }
        }

    override suspend fun getJobApplications(jobId: String): List<JobApplication> {
        return try {
            postgrest
                .from("job_applications")
                .select {
                    filter {
                        eq("job_id", jobId)
                    }
                    order("created_at", Order.DESCENDING)
                }
                .decodeList<JobApplication>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load job applications")
            emptyList()
        }
    }

    private fun String.toJobColumn(): String = when (this) {
        "company" -> "company_name"
        "skillsRequired" -> "skills"
        "applicationDeadline" -> "deadline"
        "salaryMin" -> "salary_min"
        "salaryMax" -> "salary_max"
        "salaryCurrency" -> "salary_currency"
        "experienceLevel" -> "experience_level"
        "jobType" -> "job_type"
        "postedBy" -> "posted_by"
        "companyId" -> "company_id"
        "isActive" -> "is_active"
        "createdAt" -> "created_at"
        "updatedAt" -> "updated_at"
        else -> camelToSnakeCase()
    }
}
