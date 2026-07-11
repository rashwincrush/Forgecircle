package com.forgecircle.core.network

/**
 * A discriminated union representing the outcome of a network operation.
 *
 * - [Success] holds the payload on a successful call.
 * - [Error]   holds a typed [NetworkError] on failure.
 * - [Loading] signals an in-flight operation (useful for UI state).
 *
 * Usage in ViewModels / repositories:
 * ```
 * fun getProfile(): Flow<NetworkResult<Profile>> = flow {
 *     emit(NetworkResult.Loading)
 *     emit(safeApiCall { supabase.postgrest.from("profiles").selectSingle() })
 * }
 * ```
 */
sealed class NetworkResult<out T> {

    /** The operation completed successfully and produced [data]. */
    data class Success<T>(val data: T) : NetworkResult<T>()

    /** The operation failed with a typed [error]. */
    data class Error(val error: NetworkError) : NetworkResult<Nothing>()

    /** The operation is in progress. */
    data object Loading : NetworkResult<Nothing>()
}
