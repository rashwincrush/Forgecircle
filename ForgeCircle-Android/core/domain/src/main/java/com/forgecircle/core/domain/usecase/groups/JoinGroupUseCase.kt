package com.forgecircle.core.domain.usecase.groups

import com.forgecircle.core.domain.repository.GroupRepository

/**
 * Use case for joining a group.
 */
class JoinGroupUseCase(
    private val groupRepository: GroupRepository,
) {
    suspend operator fun invoke(groupId: String): Boolean =
        groupRepository.joinGroup(groupId)
}
