package com.forgecircle.core.domain.repository

/**
 * Repository for tenant language add-ons and user locale preferences.
 *
 * The backend stores language packs as purchasable add-ons tied to a tenant.
 * Users can switch between English and any locale their tenant has enabled.
 */
interface LanguageRepository {

    /**
     * Returns the list of locale codes available to the current user's tenant.
     * Always includes "en" and may include a tenant-purchased second locale.
     */
    suspend fun getAvailableLocales(): List<String>

    /**
     * Sets the current user's preferred locale after validating it is available
     * to the tenant.
     *
     * @param locale The locale code (e.g. "hi", "ar", "en").
     * @return [Result] wrapping the RPC call outcome.
     */
    suspend fun setPreferredLocale(locale: String): Result<Unit>
}
