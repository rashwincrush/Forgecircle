package com.forgecircle.core.domain.usecase.auth

import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.AuthRepository
import kotlinx.coroutines.flow.Flow

/**
 * Use case for observing the currently authenticated user's profile.
 */
class GetCurrentProfileUseCase(
    private val authRepository: AuthRepository,
) {
    operator fun invoke(): Flow<Profile?> = authRepository.getCurrentUser()
}
