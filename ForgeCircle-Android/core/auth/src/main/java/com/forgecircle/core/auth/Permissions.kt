package com.forgecircle.core.auth

/**
 * Base permission sets for each role.
 *
 * Matches the web app's `AuthContext.BASE_PERMISSIONS` exactly.
 *
 * Note: these are the *full* permissions granted to a fully-approved user.
 * Pending or rejected users receive a reduced set derived at runtime
 * by the session manager.
 */
object Permissions {

    // ── Alumni ─────────────────────────────────────────────────────────────
    val ALUMNI = setOf(
        "access:dashboard", "view:jobs", "apply:jobs", "post:jobs",
        "view:job_applications", "access:events", "view:alumni_directory",
        "request:mentorship", "become:mentor", "access:groups", "access:news",
        "message:users", "access:profile_settings", "manage:mentor_profile",
        "manage:mentee_requests", "chat:mentees", "manage:mentoring_slots",
    )

    // ── Employer ───────────────────────────────────────────────────────────
    val EMPLOYER = setOf(
        "access:dashboard", "view:jobs", "post:jobs", "manage:jobs",
        "view:job_applications", "manage:company_profile", "access:events",
        "access:news", "access:profile_settings", "message:users",
    )

    // ── Admin ──────────────────────────────────────────────────────────────
    val ADMIN = setOf("access:all", "access:events", "events:create")

    // ── Institute Admin (tenant-layer super admin, replaces legacy super_admin) ───
    val INSTITUTE_ADMIN = setOf("access:all", "access:events", "events:create", "view:feedback_reports")

    // ── Student ────────────────────────────────────────────────────────────
    val STUDENT = setOf(
        "access:dashboard", "view:jobs", "apply:jobs", "access:events",
        "view:alumni_directory", "request:mentorship", "access:groups",
        "access:news", "message:users", "access:profile_settings",
    )

    // ── Placement Officer ──────────────────────────────────────────────────
    val PLACEMENT_OFFICER = setOf(
        "access:dashboard", "access:placement", "manage:company_crm",
        "manage:placement_drives", "view:placement_reports", "post:jobs",
        "view:jobs", "message:users", "view:alumni_directory", "access:profile_settings",
    )

    /**
     * Returns the full permission set for the given [role].
     */
    fun forRole(role: AppRole): Set<String> = when (role) {
        AppRole.ALUMNI -> ALUMNI
        AppRole.EMPLOYER -> EMPLOYER
        AppRole.ADMIN -> ADMIN
        AppRole.INSTITUTE_ADMIN -> INSTITUTE_ADMIN
        AppRole.STUDENT -> STUDENT
        AppRole.PLACEMENT_OFFICER -> PLACEMENT_OFFICER
    }
}
