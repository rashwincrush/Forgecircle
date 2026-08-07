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
            return flow { emit(emptyList()) }
        }
        return auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(emptyList()) }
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
                            send(notifications)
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
