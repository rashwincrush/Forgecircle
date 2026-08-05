package com.forgecircle.app.notification

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import androidx.core.app.NotificationCompat
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import com.forgecircle.app.MainActivity
import com.forgecircle.app.R
import com.forgecircle.core.network.SupabaseConfig
import com.forgecircle.core.network.createSupabaseClient
import com.forgecircle.core.common.config.SupabaseConfigProvider
import dagger.hilt.android.AndroidEntryPoint
import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.auth.auth
import io.github.jan.supabase.postgrest.postgrest
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import timber.log.Timber
import javax.inject.Inject
import java.time.Instant

@AndroidEntryPoint
class ForgeCircleMessagingService : FirebaseMessagingService() {

    @Inject
    lateinit var supabaseClient: SupabaseClient

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    companion object {
        private const val CHANNEL_ID_GENERAL = "forgecircle_general"
        private const val CHANNEL_ID_MESSAGES = "forgecircle_messages"
        private const val CHANNEL_ID_JOBS = "forgecircle_jobs"
        private const val CHANNEL_ID_EVENTS = "forgecircle_events"
    }

    override fun onNewToken(token: String) {
        super.onNewToken(token)
        Timber.d("FCM token refreshed")
        registerTokenWithBackend(token)
    }

    override fun onCreate() {
        super.onCreate()
        // Register token on service creation (covers first-launch case)
        com.google.firebase.messaging.FirebaseMessaging.getInstance().token
            .addOnCompleteListener { task ->
                if (task.isSuccessful) {
                    task.result?.let { registerTokenWithBackend(it) }
                }
            }
    }

    private fun registerTokenWithBackend(token: String) {
        val userId = supabaseClient.auth.currentSessionOrNull()?.user?.id
        if (userId == null) {
            Timber.w("Cannot register push token: no authenticated user")
            return
        }

        scope.launch {
            try {
                supabaseClient.postgrest.from("push_tokens").upsert(
                    mapOf(
                        "user_id" to userId.toString(),
                        "token" to token,
                        "platform" to "android",
                        "is_active" to true,
                        "updated_at" to Instant.now().toString(),
                    ),
                ) {
                    onConflict = "user_id,token"
                }
                Timber.d("Push token registered with backend")
            } catch (e: Exception) {
                Timber.e(e, "Failed to register push token with backend")
            }
        }
    }

    override fun onMessageReceived(message: RemoteMessage) {
        super.onMessageReceived(message)

        val title = message.notification?.title ?: message.data["title"] ?: "ForgeCircle"
        val body = message.notification?.body ?: message.data["body"] ?: ""
        val type = message.data["type"] ?: "general"

        val channelId = when (type) {
            "message", "dm" -> CHANNEL_ID_MESSAGES
            "job", "job_alert" -> CHANNEL_ID_JOBS
            "event", "event_reminder" -> CHANNEL_ID_EVENTS
            else -> CHANNEL_ID_GENERAL
        }

        showNotification(title, body, channelId, type)
    }

    private fun showNotification(
        title: String,
        body: String,
        channelId: String,
        type: String,
    ) {
        val notificationManager = getSystemService(NotificationManager::class.java)

        // Create channel if needed
        notificationManager.getNotificationChannel(channelId) ?: run {
            val channel = NotificationChannel(
                channelId,
                channelId.replace("forgecircle_", "").replaceFirstChar { it.uppercase() },
                NotificationManager.IMPORTANCE_DEFAULT,
            )
            notificationManager.createNotificationChannel(channel)
        }

        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("notification_type", type)
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            System.currentTimeMillis().toInt(),
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        val notification = NotificationCompat.Builder(this, channelId)
            .setContentTitle(title)
            .setContentText(body)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .build()

        notificationManager.notify(System.currentTimeMillis().toInt(), notification)
    }
}
