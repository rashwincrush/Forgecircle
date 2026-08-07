package com.forgecircle.feature.dashboard

import com.forgecircle.core.auth.AppRole
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.AdminRepository
import com.forgecircle.core.domain.repository.CompanyRepository
import com.forgecircle.core.domain.repository.EventRepository
import com.forgecircle.core.domain.repository.JobRepository
import com.forgecircle.core.domain.repository.MentorshipRepository
import com.forgecircle.core.domain.repository.NotificationRepository
import com.forgecircle.core.domain.repository.PlacementRepository
import com.forgecircle.core.domain.repository.SupportRepository
import com.google.common.truth.Truth.assertThat
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flowOf
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Before
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class DashboardViewModelTest {

    private val testDispatcher = UnconfinedTestDispatcher()
    private lateinit var viewModel: DashboardViewModel

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        viewModel = DashboardViewModel(
            jobRepository = FakeJobRepository(),
            eventRepository = FakeEventRepository(),
            notificationRepository = FakeNotificationRepository(),
            mentorshipRepository = FakeMentorshipRepository(),
            adminRepository = FakeAdminRepository(),
            placementRepository = FakePlacementRepository(),
            companyRepository = FakeCompanyRepository(),
            supportRepository = FakeSupportRepository(),
        )
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `loadForRole populates stats and welcome message for student`() = runTest {
        viewModel.loadForRole(AppRole.STUDENT, "Alex")

        val state = viewModel.uiState.value
        assertThat(state.welcomeMessage).isEqualTo("Welcome back, Alex")
        assertThat(state.stats).isNotEmpty()
        assertThat(state.quickActions).isNotEmpty()
        assertThat(state.isLoading).isFalse()
    }

    @Test
    fun `loadForRole returns admin stats for admin role`() = runTest {
        viewModel.loadForRole(AppRole.ADMIN, "Admin")

        val state = viewModel.uiState.value
        assertThat(state.stats).hasSize(6)
        assertThat(state.quickActions).hasSize(3)
    }
}

// Minimal fake repositories matching actual interface signatures
private class FakeJobRepository : JobRepository {
    override suspend fun getJobs(query: String?, filters: Map<String, String>, offset: Int, limit: Int) =
        PaginatedResult<com.forgecircle.core.domain.model.Job>(emptyList(), 0, false)
    override fun getJobsStream(): Flow<List<com.forgecircle.core.domain.model.Job>> = flowOf(emptyList())
    override suspend fun getJob(id: String) = null
    override suspend fun createJob(job: com.forgecircle.core.domain.model.Job) = null
    override suspend fun updateJob(id: String, updates: Map<String, Any?>) = null
    override suspend fun deleteJob(id: String) = false
    override suspend fun applyForJob(jobId: String, coverLetter: String?, resumeUrl: String?) = null
    override fun getMyApplications(): Flow<List<com.forgecircle.core.domain.model.JobApplication>> = flowOf(emptyList())
    override suspend fun getJobApplications(jobId: String) = emptyList<com.forgecircle.core.domain.model.JobApplication>()
}

private class FakeEventRepository : EventRepository {
    override suspend fun getEvents(offset: Int, limit: Int) =
        PaginatedResult<com.forgecircle.core.domain.model.Event>(emptyList(), 0, false)
    override fun getEventsStream(): Flow<List<com.forgecircle.core.domain.model.Event>> = flowOf(emptyList())
    override suspend fun getEvent(id: String) = null
    override suspend fun createEvent(event: com.forgecircle.core.domain.model.Event) = null
    override suspend fun rsvpEvent(eventId: String, status: String) = false
    override fun getMyRegistrations(): Flow<List<com.forgecircle.core.domain.model.Event>> = flowOf(emptyList())
}

private class FakeNotificationRepository : NotificationRepository {
    override fun getNotifications(): Flow<List<com.forgecircle.core.domain.model.NotificationItem>> = flowOf(emptyList())
    override fun getUnreadCount(): Flow<Int> = flowOf(0)
    override suspend fun markAsRead(notificationId: String) = false
    override suspend fun markAllAsRead() = false
    override suspend fun getPreferences() = null
    override suspend fun updatePreferences(preferences: com.forgecircle.core.domain.model.NotificationPreferences) = null
}

private class FakeMentorshipRepository : MentorshipRepository {
    override suspend fun findMentors(query: String?, expertiseAreas: List<String>, offset: Int, limit: Int) =
        PaginatedResult<Profile>(emptyList(), 0, false)
    override suspend fun sendRequest(mentorId: String, message: String) = null
    override fun getMyRequests(): Flow<List<com.forgecircle.core.domain.model.MentorshipRelationship>> = flowOf(emptyList())
    override fun getRequestsToMe(): Flow<List<com.forgecircle.core.domain.model.MentorshipRelationship>> = flowOf(emptyList())
    override suspend fun acceptRequest(requestId: String) = null
    override suspend fun rejectRequest(requestId: String) = false
    override suspend fun getMentorAvailability(mentorId: String) = emptyList<com.forgecircle.core.domain.model.MentorAvailability>()
}

private class FakeAdminRepository : AdminRepository {
    override fun getWorklist(): Flow<List<Profile>> = flowOf(emptyList())
    override suspend fun getUsers(query: String?, role: String?, approvalStatus: String?, offset: Int, limit: Int) =
        PaginatedResult<Profile>(emptyList(), 0, false)
    override suspend fun getActivityLogs(offset: Int, limit: Int) = emptyList<Map<String, String>>()
    override suspend fun approveUser(userId: String): Profile? = null
    override suspend fun rejectUser(userId: String) = false
    override suspend fun blockUser(userId: String): Profile? = null
}

private class FakePlacementRepository : PlacementRepository {
    override suspend fun getDrives(status: String?, offset: Int, limit: Int) =
        PaginatedResult<com.forgecircle.core.domain.model.PlacementDrive>(emptyList(), 0, false)
    override fun getDrivesStream(): Flow<List<com.forgecircle.core.domain.model.PlacementDrive>> = flowOf(emptyList())
    override suspend fun getDrive(id: String) = null
    override suspend fun applyToDrive(driveId: String, resumeUrl: String?) = null
    override fun getStudentProfile(): Flow<com.forgecircle.core.domain.model.StudentPlacementProfile?> = flowOf(null)
    override suspend fun getDriveApplicants(driveId: String) = emptyList<com.forgecircle.core.domain.model.StudentPlacementProfile>()
}

private class FakeCompanyRepository : CompanyRepository {
    override suspend fun getCompanies(query: String?, offset: Int, limit: Int) =
        PaginatedResult<com.forgecircle.core.domain.model.Company>(emptyList(), 0, false)
    override fun getCompaniesStream(): Flow<List<com.forgecircle.core.domain.model.Company>> = flowOf(emptyList())
    override suspend fun getCompany(id: String) = null
    override suspend fun updateCompany(id: String, updates: Map<String, Any?>) = null
}

private class FakeSupportRepository : SupportRepository {
    override suspend fun getOpenTicketCount() = 0
}
