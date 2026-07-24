package com.forgecircle.core.data.repository

import com.forgecircle.core.common.util.toJsonElement
import com.forgecircle.core.domain.model.NotificationItem
import com.forgecircle.core.domain.model.NotificationPreferences
import com.forgecircle.core.domain.repository.NotificationRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.auth.SessionStatus
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.query.Order
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.map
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
) : NotificationRepository {

    override fun getNotifications(): Flow<List<NotificationItem>> =
        auth.sessionStatus.flatMapLatest { status ->
            val userId = (status as? SessionStatus.Authenticated)?.session?.user?.id
            if (userId == null) {
                flow { emit(emptyList()) }
            } else {
                flow {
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
                        emit(results)
                    } catch (e: Exception) {
                        Timber.e(e, "Failed to load notifications")
                        emit(emptyList())
                    }
                }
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
