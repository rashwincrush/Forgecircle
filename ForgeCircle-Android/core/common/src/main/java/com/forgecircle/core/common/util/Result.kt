package com.forgecircle.core.common.util

/**
 * A generic result wrapper for asynchronous operations.
 *
 * Mirrors the pattern used across feature modules so that UI layers can
 * react to [Loading], [Success], and [Error] states uniformly.
 */
sealed class Result<out T> {
    data class Success<T>(val data: T) : Result<T>()
    data class Error(val exception: Throwable, val message: String? = null) : Result<Nothing>()
    data object Loading : Result<Nothing>()
}

/**
 * Convenience builder that wraps a suspending or blocking [block] in a [Result].
 *
 * Any [Exception] thrown inside [block] is caught and returned as [Result.Error].
 */
inline fun <T> resultOf(block: () -> T): Result<T> = try {
    Result.Success(block())
} catch (e: Exception) {
    Result.Error(e, e.message)
}
