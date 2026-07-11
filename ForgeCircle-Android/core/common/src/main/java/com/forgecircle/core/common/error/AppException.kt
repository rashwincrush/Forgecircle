package com.forgecircle.core.common.error

/**
 * Root type for all domain-specific exceptions in ForgeCircle.
 *
 * Sealed so that `when` expressions over [AppException] are exhaustive,
 * giving the UI layer compile-time guarantees that every failure mode is handled.
 */
sealed class AppException(message: String, cause: Throwable? = null) : Exception(message, cause) {

    /** Authentication failures (invalid credentials, session expired, etc.). */
    class AuthException(message: String) : AppException(message)

    /** Network-level failures (timeout, no connectivity, DNS, etc.). */
    class NetworkException(message: String, cause: Throwable? = null) : AppException(message, cause)

    /** Row-Level Security policy denied access to a resource. */
    class RlsException(message: String) : AppException(message)

    /** The requested resource does not exist. */
    class NotFoundException(message: String) : AppException(message)

    /** Client-side validation failed before the request was sent. */
    class ValidationException(message: String) : AppException(message)

    /** The server returned an error response. [code] is the HTTP status when available. */
    class ServerException(message: String, val code: Int? = null) : AppException(message)
}
