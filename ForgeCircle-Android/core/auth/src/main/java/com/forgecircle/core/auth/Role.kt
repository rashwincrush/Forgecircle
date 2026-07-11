package com.forgecircle.core.auth

/**
 * Application roles, matching the web app's `lib/roles.js` exactly.
 *
 * The six roles map 1-to-1 to the Supabase `profiles.role` column values.
 */
enum class AppRole(val label: String) {
    ALUMNI("Alumni"),
    STUDENT("Student"),
    EMPLOYER("Employer"),
    ADMIN("Admin"),
    SUPER_ADMIN("Super Admin"),
    PLACEMENT_OFFICER("Placement Officer");

    companion object {
        /**
         * Parses a role string (e.g. from a Supabase row) into an [AppRole].
         * Falls back to [ALUMNI] when the value is null or unrecognised.
         */
        fun fromString(value: String?): AppRole =
            entries.find { it.name.equals(value, ignoreCase = true) } ?: ALUMNI

        /** Roles that have admin-level access (admin, super_admin, placement_officer). */
        val ADMIN_LIKE = setOf(ADMIN, SUPER_ADMIN, PLACEMENT_OFFICER)

        /** Roles that count as placement staff (admin, super_admin, placement_officer). */
        val PLACEMENT_STAFF = setOf(ADMIN, SUPER_ADMIN, PLACEMENT_OFFICER)
    }

    /** `true` for admin, super_admin, and placement_officer. */
    val isAdminLike: Boolean get() = this in ADMIN_LIKE

    /** `true` for admin, super_admin, and placement_officer. */
    val isPlacementStaff: Boolean get() = this in PLACEMENT_STAFF
}
