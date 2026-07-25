package com.forgecircle.core.common.util

import kotlinx.datetime.Clock
import kotlinx.datetime.DateTimeUnit
import kotlinx.datetime.Instant
import kotlinx.datetime.LocalDate
import kotlinx.datetime.LocalDateTime
import kotlinx.datetime.TimeZone
import kotlinx.datetime.atStartOfDayIn
import kotlinx.datetime.minus
import kotlinx.datetime.toInstant
import kotlinx.datetime.toLocalDateTime
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Date and time formatting utilities built on kotlinx-datetime.
 *
 * All formatting goes through the device [Locale] so that dates are
 * presented in the user's preferred style.
 */
object DateTimeUtils {

    private val isoFormatter = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.getDefault())
    private val dateFormatter = SimpleDateFormat("MMM d, yyyy", Locale.getDefault())
    private val dateTimeFormatter = SimpleDateFormat("MMM d, yyyy 'at' h:mm a", Locale.getDefault())
    private val timeFormatter = SimpleDateFormat("h:mm a", Locale.getDefault())
    private val shortDateFormatter = SimpleDateFormat("MMM d", Locale.getDefault())

    // ── Instant / ISO helpers ──────────────────────────────────────────────

    /**
     * Parses an ISO-8601 timestamp string into an [Instant].
     * Returns `null` if the string cannot be parsed.
     */
    fun parseInstant(isoString: String?): Instant? {
        if (isoString.isNullOrBlank()) return null
        return runCatching { Instant.parse(isoString) }.getOrNull()
    }

    /**
     * Converts an [Instant] to a [LocalDate] in the given [timeZone].
     */
    fun toLocalDate(instant: Instant, timeZone: TimeZone = TimeZone.currentSystemDefault()): LocalDate =
        instant.toLocalDateTime(timeZone).date

    /**
     * Converts an [Instant] to a [LocalDateTime] in the given [timeZone].
     */
    fun toLocalDateTime(instant: Instant, timeZone: TimeZone = TimeZone.currentSystemDefault()): LocalDateTime =
        instant.toLocalDateTime(timeZone)

    // ── Display formatting ─────────────────────────────────────────────────

    /**
     * Formats an [Instant] as "MMM d, yyyy" (e.g. "Jul 10, 2026").
     */
    fun formatDate(instant: Instant): String {
        return dateFormatter.format(Date(instant.toEpochMilliseconds()))
    }

    /**
     * Formats an [Instant] as "MMM d, yyyy at h:mm a"
     * (e.g. "Jul 10, 2026 at 2:30 PM").
     */
    fun formatDateTime(instant: Instant): String {
        return dateTimeFormatter.format(Date(instant.toEpochMilliseconds()))
    }

    /**
     * Formats an [Instant] as a time-only string "h:mm a" (e.g. "2:30 PM").
     */
    fun formatTime(instant: Instant): String {
        return timeFormatter.format(Date(instant.toEpochMilliseconds()))
    }

    /**
     * Formats an [Instant] as a short date "MMM d" (e.g. "Jul 10").
     */
    fun formatShortDate(instant: Instant): String {
        return shortDateFormatter.format(Date(instant.toEpochMilliseconds()))
    }

    // ── Relative time ──────────────────────────────────────────────────────

    /**
     * Returns a human-readable relative-time string such as
     * "just now", "5m ago", "3h ago", "2d ago", or a formatted date
     * for anything older than a week.
     */
    fun relativeTime(instant: Instant, now: Instant = Clock.System.now()): String {
        val diffMillis = now.toEpochMilliseconds() - instant.toEpochMilliseconds()
        val seconds = diffMillis / 1000
        val minutes = seconds / 60
        val hours = minutes / 60
        val days = hours / 24

        return when {
            seconds < 60 -> "just now"
            minutes < 60 -> "${minutes}m ago"
            hours < 24 -> "${hours}h ago"
            days < 7 -> "${days}d ago"
            else -> formatDate(instant)
        }
    }

    // ── Date arithmetic ────────────────────────────────────────────────────

    /**
     * Returns the number of whole days between [start] and [end] (inclusive of start).
     * A negative result means [end] is before [start].
     */
    fun daysBetween(start: LocalDate, end: LocalDate, timeZone: TimeZone = TimeZone.currentSystemDefault()): Long {
        val startMillis = start.atStartOfDayIn(timeZone).toEpochMilliseconds()
        val endMillis = end.atStartOfDayIn(timeZone).toEpochMilliseconds()
        return (endMillis - startMillis) / (24 * 60 * 60 * 1000)
    }

    /**
     * Returns `true` if the given [instant] is today in the supplied [timeZone].
     */
    fun isToday(instant: Instant, timeZone: TimeZone = TimeZone.currentSystemDefault()): Boolean {
        val today = Clock.System.now().toLocalDateTime(timeZone).date
        return toLocalDate(instant, timeZone) == today
    }

    /**
     * Returns `true` if the given [instant] falls within the current calendar
     * week (starting Monday) in the supplied [timeZone].
     */
    fun isThisWeek(instant: Instant, timeZone: TimeZone = TimeZone.currentSystemDefault()): Boolean {
        val now = Clock.System.now().toLocalDateTime(timeZone).date
        val dayOfWeek = now.dayOfWeek.ordinal + 1 // 1 = Monday … 7 = Sunday
        val monday = now.minus(dayOfWeek - 1, DateTimeUnit.DAY)
        val instantDate = toLocalDate(instant, timeZone)
        return instantDate >= monday && instantDate <= now
    }
}
