package com.forgecircle.core.network

import io.github.jan.supabase.auth.exception.AuthRestException
import io.github.jan.supabase.exceptions.HttpRequestException
import io.github.jan.supabase.exceptions.RestException
import io.github.jan.supabase.postgrest.exception.PostgrestRestException
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.onStart
import timber.log.Timber
import java.io.IOException

// ---------------------------------------------------------------------------
//  Core safe-call wrapper
// ---------------------------------------------------------------------------

/**
 * Wraps a suspending API [block] in a try/catch and maps the result to a
 * [NetworkResult].
 *
 * - On success returns [NetworkResult.Success] with the payload.
 * - On failure maps the throwable to a typed [NetworkError] via
 *   [Throwable.toNetworkError] and returns [NetworkResult.Error].
 * - [CancellationException] is always re-thrown — coroutine cancellation must
 *   never be swallowed.
 *
 * Typical usage in a repository:
 * ```
 * suspend fun fetchProfile(id: String): NetworkResult<Profile> =
 *     safeApiCall { supabase.postgrest.from("profiles").select { filter { eq("id", id) } }.decodeSingle() }
 * ```
 */
suspend fun <T> safeApiCall(block: suspend () -> T): NetworkResult<T> =
    try {
        NetworkResult.Success(block())
    } catch (e: CancellationException) {
        throw e
    } catch (e: Throwable) {
        Timber.e(e, "safeApiCall failed")
        NetworkResult.Error(e.toNetworkError())
    }

// ---------------------------------------------------------------------------
//  Flow extensions
// ---------------------------------------------------------------------------

/**
 * Converts a [Flow] of raw values into a [Flow] of [NetworkResult]s.
 *
 * Each emission is wrapped in [NetworkResult.Success]. If the upstream flow
 * throws, the exception is mapped to [NetworkResult.Error] via
 * [Throwable.toNetworkError] and emitted, then the flow completes.
 *
 * [CancellationException] is re-thrown and never swallowed.
 *
 * Usage:
 * ```
 * supabase.realtime.postgresChangeFlow("public.profiles") { ... }
 *     .asNetworkResult()
 * ```
 */
fun <T> Flow<T>.asNetworkResult(): Flow<NetworkResult<T>> = this
    .map<T, NetworkResult<T>> { NetworkResult.Success(it) }
    .catch { e ->
        if (e is CancellationException) throw e
        Timber.e(e, "Flow.asNetworkResult caught error")
        emit(NetworkResult.Error(e.toNetworkError()))
    }

/**
 * Same as [asNetworkResult] but emits [NetworkResult.Loading] before the
 * first upstream emission. Ideal for one-shot repository flows consumed by
 * ViewModels that need an explicit loading state.
 *
 * Usage:
 * ```
 * fun getProfile(id: String): Flow<NetworkResult<Profile>> =
 *     flow { emit(supabase.postgrest.from("profiles").selectSingle()) }
 *         .withLoading()
 * ```
 */
fun <T> Flow<T>.withLoading(): Flow<NetworkResult<T>> = this
    .asNetworkResult()
    .onStart { emit(NetworkResult.Loading) }

// ---------------------------------------------------------------------------
//  Throwable → NetworkError mapping
// ---------------------------------------------------------------------------

/**
 * Maps a [Throwable] produced by the Supabase Kotlin SDK (or the underlying
 * Ktor/Java networking stack) to a typed [NetworkError].
 *
 * Mapping order (most specific first):
 * 1. [AuthRestException]   → [NetworkError.AuthError]
 * 2. [PostgrestRestException] with RLS-style code → [NetworkError.RlsError]
 * 3. [RestException]       → status-based mapping (401 → Auth, 403 → RLS, …)
 * 4. [HttpRequestException] → [NetworkError.NetworkException]
 * 5. [IOException]         → [NetworkError.NetworkException]
 * 6. anything else         → [NetworkError.Unknown]
 */
fun Throwable.toNetworkError(): NetworkError = when (this) {
    is AuthRestException -> NetworkError.AuthError(
        message = errorDescription.ifBlank { error },
    )

    is PostgrestRestException -> {
        // PostgreSQL code 42501 = insufficient_privilege (RLS denial)
        if (code == "42501" || statusCode == 403) {
            NetworkError.RlsError(message = message ?: error)
        } else {
            restExceptionToNetworkError()
        }
    }

    is RestException -> restExceptionToNetworkError()

    is HttpRequestException -> NetworkError.NetworkException(
        message = message ?: "HTTP request failed",
    )

    is IOException -> NetworkError.NetworkException(
        message = message ?: "Network I/O error",
    )

    else -> NetworkError.Unknown(
        message = message ?: this::class.java.simpleName,
    )
}

/**
 * Maps a [RestException] to a [NetworkError] based on its HTTP status code.
 */
private fun RestException.restExceptionToNetworkError(): NetworkError = when (statusCode) {
    401 -> NetworkError.AuthError(message = message ?: error)
    403 -> NetworkError.RlsError(message = message ?: error)
    425 -> NetworkError.RlsError(message = message ?: error)
    else -> NetworkError.HttpError(code = statusCode, message = message ?: error)
}
