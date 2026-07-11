package com.forgecircle.core.domain.usecase.admin

import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.AdminRepository
import kotlinx.coroutines.flow.Flow

/**
 * Use case for observing the admin worklist (users pending approval).
 */
class GetWorklistUseCase(
    private val adminRepository: AdminRepository,
) {
    operator fun invoke(): Flow<List<Profile>> = adminRepository.getWorklist()
}
