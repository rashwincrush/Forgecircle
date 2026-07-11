package com.forgecircle.core.domain.usecase.auth

import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.AuthRepository

/**
 * Use case for signing in with email and password.
 */
class SignInUseCase(
    private val authRepository: AuthRepository,
) {
    suspend operator fun invoke(email: String, password: String): Profile? =
        authRepository.signIn(email, password)
}
