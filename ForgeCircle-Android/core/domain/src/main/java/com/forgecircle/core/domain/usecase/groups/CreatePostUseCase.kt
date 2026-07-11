package com.forgecircle.core.domain.usecase.groups

import com.forgecircle.core.domain.model.GroupPost
import com.forgecircle.core.domain.repository.GroupRepository

/**
 * Use case for creating a post (or comment) in a group.
 */
class CreatePostUseCase(
    private val groupRepository: GroupRepository,
) {
    suspend operator fun invoke(
        groupId: String,
        content: String,
        imageUrl: String? = null,
        parentPostId: String? = null,
    ): GroupPost? = groupRepository.createPost(groupId, content, imageUrl, parentPostId)
}
