package com.forgecircle.core.data.repository

import com.forgecircle.core.database.dao.FeatureFlagDao
import com.forgecircle.core.database.entity.FeatureFlagEntity
import com.forgecircle.core.domain.model.FeatureFlag
import com.forgecircle.core.domain.repository.FeatureFlagRepository
import io.github.jan.supabase.postgrest.Postgrest
import javax.inject.Inject
import javax.inject.Singleton
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.callbackFlow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.launch
import timber.log.Timber

/**
 * Data-layer implementation of [FeatureFlagRepository].
 *
 * Reads are backed by [FeatureFlagDao] for offline evaluation. On first
 * subscription to [getFlags], the cache is refreshed from Supabase in the
 * background; failures leave the cached values unchanged.
 */
@Singleton
class FeatureFlagRepositoryImpl @Inject constructor(
    private val featureFlagDao: FeatureFlagDao,
    private val postgrest: Postgrest,
) : FeatureFlagRepository {

    override fun getFlags(): Flow<List<FeatureFlag>> = callbackFlow {
        val refreshJob = launch { refreshFlags() }

        featureFlagDao.observeAll()
            .map { entities -> entities.map { it.toDomain() } }
            .collect { flags ->
                send(flags)
            }

        awaitClose { refreshJob.cancel() }
    }

    override suspend fun isFlagEnabled(key: String, default: Boolean): Boolean {
        val cached = featureFlagDao.getByKey(key)
        if (cached != null) return cached.isEnabled

        return try {
            postgrest
                .from("feature_flags")
                .select {
                    filter { eq("key", key) }
                }
                .decodeSingleOrNull<FeatureFlag>()
                ?.isEnabled
                ?: default
        } catch (e: Exception) {
            Timber.e(e, "Failed to check feature flag: $key")
            default
        }
    }

    private suspend fun refreshFlags() {
        try {
            val flags = postgrest
                .from("feature_flags")
                .select()
                .decodeList<FeatureFlag>()

            val now = System.currentTimeMillis()
            featureFlagDao.upsertAll(
                flags.map { it.toEntity(now) },
            )
            Timber.d("Refreshed ${flags.size} feature flags")
        } catch (e: Exception) {
            Timber.e(e, "Failed to refresh feature flags")
        }
    }

    private fun FeatureFlagEntity.toDomain(): FeatureFlag = FeatureFlag(
        key = key,
        isEnabled = isEnabled,
        description = null,
    )

    private fun FeatureFlag.toEntity(cachedAt: Long): FeatureFlagEntity = FeatureFlagEntity(
        key = key,
        isEnabled = isEnabled,
        cachedAt = cachedAt,
    )
}
