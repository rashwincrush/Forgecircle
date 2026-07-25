package com.forgecircle.core.common.error

import timber.log.Timber

/**
 * Centralised error-handling utility.
 *
 * Maps arbitrary [Throwable]s to typed [AppException]s and provides
 * a single place for logging so that feature modules don't each
 * implement their own try/catch boilerplate.
 */
object ErrorHandler {

    /**
     * Converts any [Throwable] into an [AppException].
     *
     * If the throwable is already an [AppException] it is returned as-is.
     * Otherwise a heuristic maps common exception types to the most
     * appropriate [AppException] subclass.
     */
    fun toAppException(throwable: Throwable): AppException {
        if (throwable is AppException) return throwable

        val message = throwable.message ?: "Unknown error"

        return when {
            message.contains("network", ignoreCase = true) ||
                message.contains("timeout", ignoreCase = true) ||
                message.contains("failed to connect", ignoreCase = true) -> {
                AppException.NetworkException(message, throwable)
            }

            message.contains("jwt", ignoreCase = true) ||
                message.contains("token", ignoreCase = true) ||
                message.contains("unauthorized", ignoreCase = true) ||
                message.contains("401", ignoreCase = true) -> {
                AppException.AuthException(message)
            }

            message.contains("forbidden", ignoreCase = true) ||
                message.contains("403", ignoreCase = true) ||
                message.contains("rls", ignoreCase = true) -> {
                AppException.RlsException(message)
            }

            message.contains("not found", ignoreCase = true) ||
                message.contains("404", ignoreCase = true) -> {
                AppException.NotFoundException(message)
            }

            message.contains("validation", ignoreCase = true) ||
                message.contains("invalid", ignoreCase = true) -> {
                AppException.ValidationException(message)
            }

            message.contains("500", ignoreCase = true) ||
                message.contains("502", ignoreCase = true) ||
                message.contains("503", ignoreCase = true) -> {
                AppException.ServerException(message)
            }

            else -> AppException.ServerException(message)
        }
    }

    /**
     * Logs an error with a contextual [tag] and returns the mapped [AppException].
     *
     * Use this in repository / manager layers so that every failure is
     * both logged and converted in one call.
     */
    fun handle(throwable: Throwable, tag: String = "ForgeCircle"): AppException {
        val appException = toAppException(throwable)
        Timber.tag(tag).e(throwable, appException.message)
        return appException
    }

    /**
     * Returns a human-readable message suitable for display in the UI.
     */
    fun userMessage(appException: AppException): String = when (appException) {
        is AppException.AuthException ->
            "Authentication failed. Please sign in again."
        is AppException.NetworkException ->
            "Network error. Check your connection and try again."
        is AppException.RlsException ->
            "You don't have permission to access this resource."
        is AppException.NotFoundException ->
            "The requested item could not be found."
        is AppException.ValidationException ->
            appException.message ?: "Validation error."
        is AppException.ServerException ->
            "Server error. Please try again later."
    }
}
