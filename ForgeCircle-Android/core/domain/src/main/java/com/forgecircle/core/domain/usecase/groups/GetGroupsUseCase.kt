package com.forgecircle.core.domain.usecase.groups

import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Group
import com.forgecircle.core.domain.repository.GroupRepository

/**
 * Use case for fetching a paginated list of groups.
 */
class GetGroupsUseCase(
    private val groupRepository: GroupRepository,
) {
    suspend operator fun invoke(
        query: String? = null,
        offset: Int = 0,
        limit: Int = 20,
    ): PaginatedResult<Group> = groupRepository.getGroups(query, offset, limit)
}
