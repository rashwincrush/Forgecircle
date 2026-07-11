package com.forgecircle.core.common.util

/**
 * String manipulation utilities for display formatting,
 * PII masking, and common text transformations.
 */
object StringUtils {

    // ── Email masking ──────────────────────────────────────────────────────

    /**
     * Masks an email address for privacy-conscious display.
     *
     * "john.doe@forgecircle.com" → "j••••e@forgecircle.com"
     *
     * If the local part is 2 characters or fewer it is returned as-is.
     */
    fun maskEmail(email: String?): String {
        if (email.isNullOrBlank()) return ""
        val atIndex = email.indexOf('@')
        if (atIndex <= 0) return email

        val local = email.substring(0, atIndex)
        val domain = email.substring(atIndex)

        if (local.length <= 2) return email

        val masked = local.first() + "•".repeat(local.length - 2) + local.last()
        return "$masked$domain"
    }

    // ── Initials ───────────────────────────────────────────────────────────

    /**
     * Extracts up to [maxInitials] uppercase initials from a full name.
     *
     * "John Doe" → "JD"
     * "Mary Jane Watson" → "MJ" (when maxInitials = 2)
     */
    fun initials(fullName: String?, maxInitials: Int = 2): String {
        if (fullName.isNullOrBlank()) return ""
        return fullName
            .trim()
            .split(Regex("\\s+"))
            .take(maxInitials)
            .joinToString("") { word ->
                word.firstOrNull()?.uppercaseChar()?.toString() ?: ""
            }
    }

    // ── Name formatting ────────────────────────────────────────────────────

    /**
     * Returns a capitalized version of [name] where each word starts
     * with an uppercase letter and the rest is lowercase.
     */
    fun capitalizeName(name: String?): String {
        if (name.isNullOrBlank()) return ""
        return name.trim().lowercase()
            .split(Regex("\\s+"))
            .joinToString(" ") { word ->
                word.replaceFirstChar { it.uppercase() }
            }
    }

    // ── Truncation ─────────────────────────────────────────────────────────

    /**
     * Truncates [text] to [maxLen] characters, appending an ellipsis
     * if the original text was longer.
     */
    fun truncate(text: String?, maxLen: Int): String {
        if (text.isNullOrBlank()) return ""
        if (text.length <= maxLen) return text
        return text.take(maxLen - 1).trimEnd() + "…"
    }

    // ── Phone masking ──────────────────────────────────────────────────────

    /**
     * Masks a phone number, showing only the last 4 digits.
     *
     * "+1 (555) 123-4567" → "•••-•••-4567"
     */
    fun maskPhone(phone: String?): String {
        if (phone.isNullOrBlank()) return ""
        val digits = phone.filter { it.isDigit() }
        if (digits.length < 4) return "•".repeat(phone.length)
        val lastFour = digits.takeLast(4)
        return "•••-•••-$lastFour"
    }

    // ── Validation helpers ─────────────────────────────────────────────────

    /**
     * Returns `true` if [email] is a syntactically valid email address.
     */
    fun isValidEmail(email: String?): Boolean {
        if (email.isNullOrBlank()) return false
        val regex = Regex("^[A-Za-z0-9+_.-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$")
        return regex.matches(email.trim())
    }

    /**
     * Returns `true` if [value] is null, empty, or contains only whitespace.
     */
    fun isBlank(value: String?): Boolean = value.isNullOrBlank()

    // ── Slug / URL helpers ─────────────────────────────────────────────────

    /**
     * Converts [text] into a URL-friendly slug.
     *
     * "Hello World! 2026" → "hello-world-2026"
     */
    fun slugify(text: String?): String {
        if (text.isNullOrBlank()) return ""
        return text
            .trim()
            .lowercase()
            .replace(Regex("[^a-z0-9\\s-]"), "")
            .replace(Regex("\\s+"), "-")
            .replace(Regex("-+"), "-")
            .trim('-')
    }

    // ── Pluralisation ──────────────────────────────────────────────────────

    /**
     * Returns a pluralised label: "1 item" vs. "5 items".
     */
    fun pluralize(count: Int, singular: String, plural: String? = null): String {
        val word = if (count == 1) singular else (plural ?: "${singular}s")
        return "$count $word"
    }
}
