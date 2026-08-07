package com.forgecircle.core.auth

/**
 * Application roles, matching the web app's role constants.
 *
 * The roles map to the Supabase `profiles.primary_role` column values.
 * institute_admin is the tenant-layer super admin (replaces legacy super_admin).
 */
enum class AppRole(val label: String) {
    ALUMNI("Alumni"),
    STUDENT("Student"),
    EMPLOYER("Employer"),
    ADMIN("Program Admin"),
    INSTITUTE_ADMIN("Institute Admin"),
    PLACEMENT_OFFICER("Placement Officer");

    companion object {
        /**
         * Parses a role string (e.g. from a Supabase row) into an [AppRole].
         * Falls back to [ALUMNI] when the value is null or unrecognised.
         * Maps legacy 'super_admin' to INSTITUTE_ADMIN.
         */
        fun fromString(value: String?): AppRole = when (value?.lowercase()?.trim()) {
            "alumni" -> ALUMNI
            "student" -> STUDENT
            "employer" -> EMPLOYER
            "admin" -> ADMIN
            "institute_admin" -> INSTITUTE_ADMIN
            "super_admin" -> INSTITUTE_ADMIN // legacy fallback
            "placement_officer" -> PLACEMENT_OFFICER
            else -> ALUMNI
        }

        /** Roles that have admin-level access (admin, institute_admin, placement_officer). */
        val ADMIN_LIKE = setOf(ADMIN, INSTITUTE_ADMIN, PLACEMENT_OFFICER)

        /** Roles that count as placement staff (admin, institute_admin, placement_officer). */
        val PLACEMENT_STAFF = setOf(ADMIN, INSTITUTE_ADMIN, PLACEMENT_OFFICER)
    }

    /** `true` for admin, institute_admin, and placement_officer. */
    val isAdminLike: Boolean get() = this in ADMIN_LIKE

    /** `true` for admin, institute_admin, and placement_officer. */
    val isPlacementStaff: Boolean get() = this in PLACEMENT_STAFF
}
