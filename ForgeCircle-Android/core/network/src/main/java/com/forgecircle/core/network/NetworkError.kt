package com.forgecircle.core.network

/**
 * Represents all recoverable error conditions that can arise from network
 * operations against the Supabase backend.
 *
 * Sealed so that `when` expressions over [NetworkError] are exhaustive.
 */
sealed class NetworkError {

    /** An HTTP response with a non-2xx status code. */
    data class HttpError(
        val code: Int,
        val message: String,
    ) : NetworkError()

    /** An authentication or authorisation failure (expired session, invalid
     *  credentials, missing JWT, etc.). */
    data class AuthError(
        val message: String,
    ) : NetworkError()

    /** A transport-level failure — no connectivity, DNS failure, timeout,
     *  SSL handshake error, etc. */
    data class NetworkException(
        val message: String,
    ) : NetworkError()

    /** A Row-Level Security policy denied the request. Typically surfaces as
     *  an empty result set or a 425/403 from PostgREST. */
    data class RlsError(
        val message: String,
    ) : NetworkError()

    /** Any error that does not fit the categories above. */
    data class Unknown(
        val message: String,
    ) : NetworkError()
}
