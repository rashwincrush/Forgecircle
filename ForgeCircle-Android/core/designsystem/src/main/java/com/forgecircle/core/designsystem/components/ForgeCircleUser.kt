package com.forgecircle.core.designsystem.components

/**
 * Minimal, dependency-free representation of the authenticated user for the
 * ForgeCircle design-system scaffold.
 *
 * The design-system module cannot depend on `core:auth`, so it defines this
 * generic user contract. The `core:auth` module's `AuthState` / user model is
 * expected to map to this at the app/feature layer.
 *
 * @property userId Stable unique identifier for the user.
 * @property fullName Display name shown in the top bar / sidebar header.
 * @property avatarUrl Optional avatar image URL (loaded via Coil). May be null.
 * @property role Human-readable role label (e.g. "alumni", "employer", "admin").
 * @property isAdmin Whether the user has admin privileges (gates the Admin Console).
 */
data class ForgeCircleUser(
    val userId: String,
    val fullName: String,
    val avatarUrl: String?,
    val role: String,
    val isAdmin: Boolean,
)
