package com.forgecircle.app.fake

import com.forgecircle.core.domain.model.Connection
import com.forgecircle.core.domain.model.Conversation
import com.forgecircle.core.domain.model.Event
import com.forgecircle.core.domain.model.Job
import com.forgecircle.core.domain.model.JobApplication
import com.forgecircle.core.domain.model.Message
import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.AdminRepository
import com.forgecircle.core.domain.repository.DirectoryRepository
import com.forgecircle.core.domain.repository.EventRepository
import com.forgecircle.core.domain.repository.JobRepository
import com.forgecircle.core.domain.repository.MessageRepository
import com.forgecircle.core.domain.repository.ProfileRepository
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flowOf

val testProfile = Profile(
    id = "p1",
    email = "test@forgecircle.app",
    fullName = "Test User",
    role = "alumni",
    headline = "Senior Engineer",
    currentJobTitle = "Engineer",
    currentCompany = "Acme",
    location = "Bangalore",
)

val testJob = Job(
    id = "j1",
    title = "Android Developer",
    company = "Acme",
    location = "Remote",
    jobType = "full-time",
    experienceLevel = "mid",
    description = "Build Android features",
)

val testEvent = Event(
    id = "e1",
    title = "Alumni Networking Meet",
    description = "Meet fellow alumni",
    eventDate = "2026-08-01",
    location = "Bangalore",
)

val testConversation = Conversation(
    id = "c1",
    lastMessage = Message(
        id = "m1",
        conversationId = "c1",
        senderId = "u2",
        content = "Hello there",
    ),
)

val testChatMessage = Message(
    id = "m2",
    conversationId = "c1",
    senderId = "u1",
    content = "Hi, how are you?",
)

class FakeProfileRepository : ProfileRepository {
    override fun getProfile(): Flow<Profile?> = flowOf(testProfile)
    override suspend fun getProfileById(id: String): Profile? = testProfile
    override suspend fun updateProfile(updates: Map<String, Any?>): Profile? = testProfile
    override suspend fun searchProfiles(query: String, offset: Int, limit: Int): PaginatedResult<Profile> =
        PaginatedResult(listOf(testProfile), 1, false)
    override suspend fun uploadAvatar(bytes: ByteArray, mimeType: String): Profile? = testProfile
}

class FakeDirectoryRepository : DirectoryRepository {
    override suspend fun searchDirectory(
        query: String,
        filters: Map<String, String>,
        offset: Int,
        limit: Int,
    ): PaginatedResult<Profile> = PaginatedResult(listOf(testProfile), 1, false)

    override suspend fun getConnectionStatus(userId: String): Connection? = null
    override suspend fun sendConnection(userId: String): Connection? = null
    override suspend fun acceptConnection(connectionId: String): Connection? = null
    override fun getConnections(): Flow<List<Connection>> = flowOf(emptyList())
    override fun getBookmarks(): Flow<List<Profile>> = flowOf(emptyList())
}

class FakeJobRepository : JobRepository {
    override suspend fun getJobs(
        query: String?,
        filters: Map<String, String>,
        offset: Int,
        limit: Int,
    ): PaginatedResult<Job> = PaginatedResult(listOf(testJob), 1, false)

    override fun getJobsStream(): Flow<List<Job>> = flowOf(emptyList())
    override suspend fun getJob(id: String): Job? = testJob
    override suspend fun createJob(job: Job): Job? = job
    override suspend fun updateJob(id: String, updates: Map<String, Any?>): Job? = testJob
    override suspend fun deleteJob(id: String): Boolean = true
    override suspend fun applyForJob(jobId: String, coverLetter: String?, resumeUrl: String?): JobApplication? = null
    override fun getMyApplications(): Flow<List<JobApplication>> = flowOf(emptyList())
    override suspend fun getJobApplications(jobId: String): List<JobApplication> = emptyList()
}

class FakeEventRepository : EventRepository {
    override suspend fun getEvents(offset: Int, limit: Int): PaginatedResult<Event> =
        PaginatedResult(listOf(testEvent), 1, false)

    override fun getEventsStream(): Flow<List<Event>> = flowOf(emptyList())
    override suspend fun getEvent(id: String): Event? = testEvent
    override suspend fun createEvent(event: Event): Event? = event
    override suspend fun rsvpEvent(eventId: String, status: String): Boolean = true
    override fun getMyRegistrations(): Flow<List<Event>> = flowOf(emptyList())
}

class FakeMessageRepository : MessageRepository {
    override fun getConversations(): Flow<List<Conversation>> = flowOf(listOf(testConversation))
    override fun getMessages(conversationId: String): Flow<List<Message>> = flowOf(listOf(testChatMessage))
    override suspend fun sendMessage(conversationId: String, content: String): Message? = testChatMessage
    override suspend fun createConversation(participantIds: List<String>): Conversation? = testConversation
}

class FakeAdminRepository : AdminRepository {
    override fun getWorklist(): Flow<List<Profile>> = flowOf(listOf(testProfile))
    override suspend fun getUsers(
        query: String?,
        role: String?,
        approvalStatus: String?,
        offset: Int,
        limit: Int,
    ): PaginatedResult<Profile> = PaginatedResult(emptyList(), 0, false)

    override suspend fun getActivityLogs(offset: Int, limit: Int): List<Map<String, String>> = emptyList()
    override suspend fun approveUser(userId: String): Profile? = testProfile
    override suspend fun rejectUser(userId: String): Boolean = true
    override suspend fun blockUser(userId: String): Profile? = testProfile
}
