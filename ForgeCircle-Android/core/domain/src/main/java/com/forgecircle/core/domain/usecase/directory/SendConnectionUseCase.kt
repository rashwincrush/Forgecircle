package com.forgecircle.core.domain.usecase.directory

import com.forgecircle.core.domain.model.Connection
import com.forgecircle.core.domain.repository.DirectoryRepository

/**
 * Use case for sending a connection request to another user.
 */
class SendConnectionUseCase(
    private val directoryRepository: DirectoryRepository,
) {
    suspend operator fun invoke(userId: String): Connection? =
        directoryRepository.sendConnection(userId)
}
