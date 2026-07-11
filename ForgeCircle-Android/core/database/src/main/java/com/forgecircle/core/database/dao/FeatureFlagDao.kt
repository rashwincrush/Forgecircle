package com.forgecircle.core.database.dao

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import com.forgecircle.core.database.entity.FeatureFlagEntity
import kotlinx.coroutines.flow.Flow

@Dao
interface FeatureFlagDao {

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsert(flag: FeatureFlagEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertAll(flags: List<FeatureFlagEntity>)

    @Query("SELECT * FROM feature_flags")
    fun observeAll(): Flow<List<FeatureFlagEntity>>

    @Query("SELECT * FROM feature_flags WHERE key = :key")
    fun observeByKey(key: String): Flow<FeatureFlagEntity?>

    @Query("SELECT * FROM feature_flags WHERE key = :key")
    suspend fun getByKey(key: String): FeatureFlagEntity?

    @Query("SELECT * FROM feature_flags")
    suspend fun getAll(): List<FeatureFlagEntity>

    @Query("DELETE FROM feature_flags WHERE key = :key")
    suspend fun deleteByKey(key: String)

    @Query("DELETE FROM feature_flags")
    suspend fun clear()

    @Query("SELECT COUNT(*) FROM feature_flags")
    fun count(): Flow<Int>
}
