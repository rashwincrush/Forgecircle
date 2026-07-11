package com.forgecircle.core.domain.usecase.auth

import com.forgecircle.core.domain.repository.AuthRepository

/**
 * Use case for signing out the current user.
 */
class SignOutUseCase(
    private val authRepository: AuthRepository,
) {
    suspend operator fun invoke() = authRepository.signOut()
}
