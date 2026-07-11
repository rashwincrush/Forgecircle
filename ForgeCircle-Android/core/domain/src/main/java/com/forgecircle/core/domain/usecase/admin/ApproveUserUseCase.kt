package com.forgecircle.core.domain.usecase.admin

import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.AdminRepository

/**
 * Use case for approving a pending user.
 */
class ApproveUserUseCase(
    private val adminRepository: AdminRepository,
) {
    suspend operator fun invoke(userId: String): Profile? =
        adminRepository.approveUser(userId)
}
