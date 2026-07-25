package com.forgecircle.core.data.repository

import com.forgecircle.core.domain.model.Profile
import com.forgecircle.core.domain.repository.LanguageRepository
import io.github.jan.supabase.auth.Auth
import io.github.jan.supabase.postgrest.Postgrest
import io.github.jan.supabase.postgrest.rpc
import javax.inject.Inject
import javax.inject.Singleton
import kotlinx.serialization.Serializable

/**
 * Data-layer implementation of [LanguageRepository] backed by Supabase RPCs.
 *
 * - [getAvailableLocales] reads the current user's tenant and calls
 *   `get_tenant_available_locales` to return the entitled locale list.
 * - [setPreferredLocale] calls `set_user_preferred_locale` to persist the
 *   user's language choice after backend validation.
 */
@Singleton
class LanguageRepositoryImpl @Inject constructor(
    private val auth: Auth,
    private val postgrest: Postgrest,
) : LanguageRepository {

    override suspend fun getAvailableLocales(): List<String> {
        val userId = auth.currentUserOrNull()?.id ?: return listOf("en")

        val profile = postgrest
            .from("profiles")
            .select {
                filter {
                    eq("id", userId)
                }
            }
            .decodeSingleOrNull<Profile>()

        val tenantId = profile?.tenantId ?: return listOf("en")

        return postgrest
            .rpc(
                "get_tenant_available_locales",
                GetTenantAvailableLocalesParams(tenantId),
            )
            .decodeAs<List<String>>()
    }

    override suspend fun setPreferredLocale(locale: String): Result<Unit> = runCatching {
        postgrest.rpc(
            "set_user_preferred_locale",
            SetUserPreferredLocaleParams(locale),
        )
    }

    @Serializable
    private data class GetTenantAvailableLocalesParams(
        val p_tenant_id: String,
    )

    @Serializable
    private data class SetUserPreferredLocaleParams(
        val p_locale: String,
    )
}
