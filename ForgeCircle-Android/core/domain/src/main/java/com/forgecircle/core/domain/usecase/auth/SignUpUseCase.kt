package com.forgecircle.core.domain.usecase.auth

import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.AuthRepository

/**
 * Use case for signing up with email, password, and optional full name.
 */
class SignUpUseCase(
    private val authRepository: AuthRepository,
) {
    suspend operator fun invoke(
        email: String,
        password: String,
        fullName: String? = null,
    ): Profile? = authRepository.signUp(email, password, fullName)
}
