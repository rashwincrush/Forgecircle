package com.forgecircle.core.domain.usecase.directory

import com.forgecircle.core.domain.model.PaginatedResult
import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.DirectoryRepository

/**
 * Use case for searching the alumni directory.
 */
class SearchDirectoryUseCase(
    private val directoryRepository: DirectoryRepository,
) {
    suspend operator fun invoke(
        query: String,
        filters: Map<String, String> = emptyMap(),
        offset: Int = 0,
        limit: Int = 20,
    ): PaginatedResult<Profile> = directoryRepository.searchDirectory(query, filters, offset, limit)
}
