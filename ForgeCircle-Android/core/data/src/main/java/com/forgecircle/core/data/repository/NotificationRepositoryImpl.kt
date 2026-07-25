package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.database.dao.NotificationDao
import com.forgecircle.core.database.entity.NotificationEntity
import com.forgecircle.core.domain.model.NotificationItem
import com.forgecircle.core.domain.model.NotificationPreferences
import com.forgecircle.core.domain.repository.NotificationRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.status.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.Order
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.callbackFlow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.launch
import kotlinx.serialization.json.JsonObject
import timber.log.Timber
import javax.inject.Inject
import javax.inject.Singleton

/**
 * Data-layer implementation of [NotificationRepository] backed by Supabase.
 *
 * Uses the `notifications` and `notification_preferences` tables.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@Singleton
class NotificationRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
    private val notificationDao: NotificationDao,
) : NotificationRepository {

    private fun mockNotificationsData(): List<NotificationItem> = listOf(
        NotificationItem(
            id = "a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11",
            userId = "debug-user-id",
            type = "job",
            title = "New job matches your profile",
            body = "Software Engineer at TechCorp was posted and matches your saved preferences.",
            data = mapOf("jobId" to "b1ffcdaa-ad1c-5f09-cc7e-7ccace491b22"),
            isRead = false,
            createdAt = "2026-07-21T09:00:00Z",
        ),
        NotificationItem(
            id = "b1ffcdaa-ad1c-5f09-cc7e-7ccace491b22",
            userId = "debug-user-id",
            type = "mentorship",
            title = "Mentorship request accepted",
            body = "Jordan Lee accepted your mentorship request. You can now schedule your first session.",
            data = mapOf("mentorshipId" to "c200debb-be2d-601a-dd8f-8ddbdf5a2c33"),
            isRead = false,
            createdAt = "2026-07-20T16:30:00Z",
        ),
        NotificationItem(
            id = "c200debb-be2d-601a-dd8f-8ddbdf5a2c33",
            userId = "debug-user-id",
            type = "event",
            title = "Annual Tech Summit starts tomorrow",
            body = "Don't forget to check in at 9:00 AM for keynotes, panels, and networking.",
            data = mapOf("eventId" to "d311fccc-cf3e-712b-ee90-9eecef6b3d44"),
            isRead = false,
            createdAt = "2026-07-19T11:00:00Z",
        ),
        NotificationItem(
            id = "d311fccc-cf3e-712b-ee90-9eecef6b3d44",
            userId = "debug-user-id",
            type = "message",
            title = "New message from Alex Johnson",
            body = "Hey! Are you planning to attend the alumni mixer this weekend?",
            data = mapOf(
                "conversationId" to "e422addd-df4e-823c-ff01-0ffd0e7c4e55",
                "senderName" to "Alex Johnson",
            ),
            isRead = true,
            createdAt = "2026-07-18T14:20:00Z",
        ),
        NotificationItem(
            id = "e422addd-df4e-823c-ff01-0ffd0e7c4e55",
            userId = "debug-user-id",
            type = "group",
            title = "You were mentioned in a group post",
            body = "Sarah Kim mentioned you in 'Product Management Alumni'.",
            data = mapOf("groupId" to "f533beee-e05f-934d-1123-123ef0f8d566"),
            isRead = true,
            createdAt = "2026-07-17T10:15:00Z",
        ),
        NotificationItem(
            id = "f533beee-e05f-934d-1123-123ef0f8d566",
            userId = "debug-user-id",
            type = "profile",
            title = "Welcome to ForgeCircle",
            body = "Complete your profile to start connecting with alumni, jobs, and events.",
            data = emptyMap(),
            isRead = true,
            createdAt = "2026-07-16T08:00:00Z",
        ),
        NotificationItem(
            id = "a644cfff-f16a-045e-2234-234f01a2788b",
            userId = "debug-user-id",
            type = "group",
            title = "New group invitation",
            body = "You were invited to join 'Android Developers Alumni'.",
            data = mapOf("groupId" to "b755c000-bc7a-b56f-cc34-3ccd3b0f7c88"),
            isRead = true,
            createdAt = "2026-07-15T13:45:00Z",
        ),
        NotificationItem(
            id = "c866d111-d27b-156f-3345-3450a1b2c3d4",
            userId = "debug-user-id",
            type = "connection",
            title = "Connection request accepted",
            body = "Taylor Morgan accepted your connection request.",
            data = mapOf("userId" to "d977e222-e38c-267f-4456-4560b2c3d4e5"),
            isRead = true,
            createdAt = "2026-07-14T09:30:00Z",
        ),
    )

    private fun NotificationEntity.toDomain(): NotificationItem = NotificationItem(
        id = id,
        userId = userId,
        type = type,
        title = title,
        body = body.orEmpty(),
        data = emptyMap(),
        isRead = isRead,
        createdAt = createdAt.takeIf { it > 0 }?.let { java.time.Instant.ofEpochMilli(it).toString() },
    )

    private fun NotificationItem.toEntity(): NotificationEntity = NotificationEntity(
        id = id,
        userId = userId,
        type = type,
        title = title,
        body = body,
        isRead = isRead,
        createdAt = createdAt?.let { runCatching { java.time.Instant.parse(it).toEpochMilli() }.getOrDefault(0L) } ?: 0L,
        cachedAt = System.currentTimeMillis(),
    )

    override fun getNotifications(): Flow<List<NotificationItem>> {
        if (auth.currentUserOrNull() == null) {
            return flow { emit(mockNotificationsData()) }
        }
        return auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(mockNotificationsData()) }
            } else {
                callbackFlow {
                    val refreshJob = launch { refreshNotifications(userId) }

                    notificationDao.observeAll()
                        .map { entities ->
                            entities
                                .filter { it.userId == userId }
                                .map { it.toDomain() }
                        }
                        .collect { notifications ->
                            send(notifications.ifEmpty { mockNotificationsData() })
                        }

                    awaitClose { refreshJob.cancel() }
                }
            }
        }
    }

    private suspend fun refreshNotifications(userId: String) {
        try {
            val results = postgrest
                .from("notifications")
                .select {
                    filter {
                        eq("user_id", userId)
                    }
                    order("created_at", Order.DESCENDING)
                }
                .decodeList<NotificationItem>()
            notificationDao.upsertAll(results.map { it.toEntity() })
            Timber.d("Cached ${results.size} notifications for user $userId")
        } catch (e: Exception) {
            Timber.e(e, "Failed to refresh notifications for user $userId")
        }
    }

    override fun getUnreadCount(): Flow<Int> =
        getNotifications().map { list -> list.count { !it.isRead } }

    override suspend fun markAsRead(notificationId: String): Boolean {
        return try {
            postgrest
                .from("notifications")
                .update({
                    set("is_read", true)
                    set("read_at", "now()")
                }) {
                    filter {
                        eq("id", notificationId)
                    }
                }
            try {
                notificationDao.getById(notificationId)?.let {
                    notificationDao.upsert(it.copy(isRead = true))
                }
            } catch (e: Exception) {
                Timber.e(e, "Failed to update cached notification")
            }
            true
        } catch (e: Exception) {
            Timber.e(e, "Failed to mark notification as read")
            false
        }
    }

    override suspend fun markAllAsRead(): Boolean {
        val userId = auth.currentUserOrNull()?.id ?: return false
        return try {
            postgrest
                .from("notifications")
                .update({
                    set("is_read", true)
                    set("read_at", "now()")
                }) {
                    filter {
                        eq("user_id", userId)
                        eq("is_read", false)
                    }
                }
            try {
                notificationDao.getAll()
                    .filter { it.userId == userId && !it.isRead }
                    .forEach { notificationDao.upsert(it.copy(isRead = true)) }
            } catch (e: Exception) {
                Timber.e(e, "Failed to update cached notifications")
            }
            true
        } catch (e: Exception) {
            Timber.e(e, "Failed to mark all notifications as read")
            false
        }
    }

    override suspend fun getPreferences(): NotificationPreferences? {
        val userId = auth.currentUserOrNull()?.id ?: return null
        return try {
            postgrest
                .from("notification_preferences")
                .select {
                    filter {
                        eq("user_id", userId)
                    }
                }
                .decodeSingleOrNull<NotificationPreferences>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to load notification preferences")
            null
        }
    }

    override suspend fun updatePreferences(preferences: NotificationPreferences): NotificationPreferences? {
        val userId = auth.currentUserOrNull()?.id ?: return null
        return try {
            val body = JsonObject(
                mapOf(
                    "user_id" to userId.toJsonElement(),
                    "email_enabled" to preferences.emailNotifications.toJsonElement(),
                    "push_enabled" to preferences.pushNotifications.toJsonElement(),
                ),
            )
            postgrest
                .from("notification_preferences")
                .upsert(body) {
                    onConflict = "user_id"
                    select()
                }
                .decodeSingleOrNull<NotificationPreferences>()
        } catch (e: Exception) {
            Timber.e(e, "Failed to update notification preferences")
            null
        }
    }
}
