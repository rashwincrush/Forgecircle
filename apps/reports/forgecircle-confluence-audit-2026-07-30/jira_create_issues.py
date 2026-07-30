#!/usr/bin/env python3
"""
Bulk Jira issue creation for the ForgeCircle Confluence audit.
Reads Atlassian credentials from ~/.atlassian_credentials at runtime (no logging).
Creates epics -> stories -> sub-tasks -> tasks/bugs -> issue links.
Outputs a JSON log of created issue keys (no credentials).
"""
import json
import os
import time
import sys
from pathlib import Path

import requests

# ── Config ──────────────────────────────────────────────────────────────────
CLOUD_ID = "063efb93-c1b5-4b1f-b7f1-8b69be52ca2f"
PROJECT_KEY = "CIRCLE"
BASE_URL = f"https://api.atlassian.com/ex/jira/{CLOUD_ID}/rest/api/3"

CRED_PATH = Path.home() / ".atlassian_credentials"
OUT_LOG = Path(__file__).with_suffix(".log.json")

ISSUE_TYPE_EPIC = "10000"
ISSUE_TYPE_STORY = "10008"
ISSUE_TYPE_SUBTASK = "10014"
ISSUE_TYPE_TASK = "10013"
ISSUE_TYPE_BUG = "10016"

CUSTOMFIELD_EPIC_NAME = "customfield_10011"
CUSTOMFIELD_EPIC_LINK = "customfield_10014"

# Priority name -> Jira priority name (standard Cloud names)
PRIORITY = {
    "P0": "Highest",
    "P1": "High",
    "P2": "Medium",
    "P3": "Low",
    "SEP": "Lowest",
}


def adf_text(text: str) -> dict:
    """Wrap plain text in Atlassian Document Format (ADF)."""
    return {
        "version": 1,
        "type": "doc",
        "content": [
            {"type": "paragraph", "content": [{"type": "text", "text": text}]}
        ],
    }


# ── Backlog data: epics -> stories -> sub-tasks ─────────────────────────────
EPICS = [
    {
        "ref": "EPIC-STRUCTURE",
        "summary": "Structure v5 — Packages, Roles & RBAC",
        "description": "Approved package/role model from Confluence root + pages 1–9. Covers 3 packages, 5 platform roles, 7 tenant roles, 6 eliminated roles, group/capability/status model, 16-feature matrix, billing rules, and 6-phase implementation path.",
        "epic_name": "Structure v5",
        "priority": "P0",
        "labels": ["structure-v5", "roles", "packages"],
    },
    {
        "ref": "EPIC-PLATOPS",
        "summary": "Platform Operations Rebuild",
        "description": "Council-verdict rebuild of the platform admin experience (6094923 + Part 1/2/3). Replaces the 20-step hidden-page tenant creation flow with a Platform Operations hub, 4-step wizard, business metrics dashboard, and role-aware views.",
        "epic_name": "Platform Operations",
        "priority": "P0",
        "labels": ["platform-ops", "v5-launch", "admin-ux"],
    },
    {
        "ref": "EPIC-INDUSTRY",
        "summary": "Industry Templates Engine",
        "description": "Conditional-GO industry/discipline template system. Start with schema/RPC fixes and apply_template_pack() engine before building the Template Studio UI or paid bundles.",
        "epic_name": "Industry Templates",
        "priority": "P1",
        "labels": ["industry-templates", "discipline", "templates"],
    },
    {
        "ref": "EPIC-DEFERRED",
        "summary": "Deferred Operational Backlog",
        "description": "18 operational items and platform tooling needs explicitly deferred from the confirmed structure. Prioritized P0–P3 plus a separate pricing phase.",
        "epic_name": "Deferred Backlog",
        "priority": "P2",
        "labels": ["deferred", "operational", "platform-tooling"],
    },
]

STORIES = [
    # ── Epic: Structure v5 ─────────────────────────────────────────────────
    {
        "ref": "FOR-001",
        "epic_ref": "EPIC-STRUCTURE",
        "summary": "Packages & Add-ons — 3 packages, 3 add-ons, upgrade paths",
        "description": "Implement the 3 approved packages (Alumni Connect, Placements, Complete Campus) and 3 add-ons (Alumni Giving, Accreditation, Languages). Enforce no downgrade, no Alumni→Placements switch, natural add-on segmentation, and bundle discount logic.",
        "priority": "P0",
        "labels": ["packages"],
    },
    {
        "ref": "FOR-002",
        "epic_ref": "EPIC-STRUCTURE",
        "summary": "Platform Roles (5) — scale-based role progression",
        "description": "Implement the 5 platform roles with scale-based activation: platform_owner, platform_admin, implementation_officer day 1; customer_success_manager at 50+ tenants; account_manager at 200+ tenants. Define role boundaries and what is NOT a role.",
        "priority": "P0",
        "labels": ["platform-roles"],
    },
    {
        "ref": "FOR-003",
        "epic_ref": "EPIC-STRUCTURE",
        "summary": "Tenant Roles (7) — role definitions, scope, billability",
        "description": "Implement the 7 tenant roles. Use module_scope JSONB for job-title variation (admin, placement_officer). Ensure alumni/student are billable only when approved; institute_owner/tenant_admin/admin/placement_officer/employer are free.",
        "priority": "P0",
        "labels": ["tenant-roles", "rbac"],
    },
    {
        "ref": "FOR-004",
        "epic_ref": "EPIC-STRUCTURE",
        "summary": "Roles Eliminated (6) — migration and replacements",
        "description": "Drop the 6 tenant-level roles (moderator, staff, faculty, recruiter, mentor, viewer) and replace with group-level roles, module_scope, capability flags, and pending/approved/rejected status states.",
        "priority": "P0",
        "labels": ["migration", "deprecated-roles"],
    },
    {
        "ref": "FOR-005",
        "epic_ref": "EPIC-STRUCTURE",
        "summary": "Group-Level Roles & Capabilities",
        "description": "Implement 4 contextual group roles (group_owner, group_admin, group_moderator, member) and 3 profile capability flags (is_mentor, is_mentee, is_event_organizer). Map chapter leader to group_admin. Implement status states.",
        "priority": "P0",
        "labels": ["groups", "capabilities"],
    },
    {
        "ref": "FOR-006",
        "epic_ref": "EPIC-STRUCTURE",
        "summary": "Feature Matrix by Package — 16 features × 3 packages",
        "description": "Seed the 16-feature catalog and package_features matrix. Implement package-based gating. Cross-module features (cross-module analytics, alumni→student mentorship, alumni job posting) are Complete-Campus-only.",
        "priority": "P0",
        "labels": ["features", "entitlements"],
    },
    {
        "ref": "FOR-007",
        "epic_ref": "EPIC-STRUCTURE",
        "summary": "Billing Rules & Staffing — billable seats and staffing counts",
        "description": "Implement billing structure: only approved alumni and students are billable. All governance roles and employers are free/unlimited. Support bundle discount logic once pricing is defined.",
        "priority": "P1",
        "labels": ["billing"],
    },
    {
        "ref": "FOR-008",
        "epic_ref": "EPIC-STRUCTURE",
        "summary": "Implementation Path (6 Phases) — phased rollout",
        "description": "Execute the 6-phase rollout: hide deprecated UI, wire permissions for 7 active roles, enforce module_scope in RLS + scope-picker UI, package activation logic, billing integration, deprecation cleanup (enum change).",
        "priority": "P0",
        "labels": ["rollout", "phases"],
    },
    {
        "ref": "FOR-009",
        "epic_ref": "EPIC-STRUCTURE",
        "summary": "Deferred Operational Items — triage and scheduling",
        "description": "Convert the 18 deferred operational items into scheduled stories. Includes approval delegation, mentorship matching UI, cross-module read, dual-identity, viewer/auditor role, module_scope picker, platform tooling, and pricing.",
        "priority": "P1",
        "labels": ["deferred"],
    },
    # ── Epic: Platform Operations Rebuild ────────────────────────────────────
    {
        "ref": "FOR-010",
        "epic_ref": "EPIC-PLATOPS",
        "summary": "Platform Operations Foundation Fixes",
        "description": "P0 foundation: update roleLabels.js (7 tenant + 5 platform roles), add Platform Operations hub to sidebar, add /platform/* routes, create provision_tenant_with_package RPC, update create_tenant/create_institution to accept package_key and seed entitlements.",
        "priority": "P0",
        "labels": ["platform-ops", "foundation"],
    },
    {
        "ref": "FOR-011",
        "epic_ref": "EPIC-PLATOPS",
        "summary": "Platform Dashboard — business metrics",
        "description": "Replace SuperAdminDashboard-V3 with a business metrics dashboard: CTAs, stat cards (Total Tenants, MRR, Active %, Churn Risk), package distribution chart, recent tenants list, and empty state. New RPC get_platform_dashboard_summary.",
        "priority": "P0",
        "labels": ["platform-ops", "dashboard"],
    },
    {
        "ref": "FOR-012",
        "epic_ref": "EPIC-PLATOPS",
        "summary": "Tenant Setup Wizard — 4-step create + package",
        "description": "Replace the 20-step hidden flow with a 4-step guided wizard: Institution Details, Package Selection (4 cards + add-ons), First Owner Invite, Review & Create. New component + provisionTenantWithPackage API.",
        "priority": "P0",
        "labels": ["platform-ops", "wizard"],
    },
    {
        "ref": "FOR-013",
        "epic_ref": "EPIC-PLATOPS",
        "summary": "Tenant List + Detail",
        "description": "Build searchable tenant list and tenant detail page with tabs (Overview, Package, Members, Activity). New RPCs get_tenant_detail and change_tenant_package.",
        "priority": "P1",
        "labels": ["platform-ops", "tenant-management"],
    },
    {
        "ref": "FOR-014",
        "epic_ref": "EPIC-PLATOPS",
        "summary": "Package Management Redesign",
        "description": "Merge PackageManagementConsole and PackageBuilder into one tool. Add tenant name search (not UUID), 3 tabs (Catalog, Entitlements, Builder), and redesigned assign modal.",
        "priority": "P1",
        "labels": ["platform-ops", "packages"],
    },
    {
        "ref": "FOR-015",
        "epic_ref": "EPIC-PLATOPS",
        "summary": "Platform Users Redesign",
        "description": "Fix role selectors to show all 5 platform roles and 7 tenant roles. Add role descriptions as tooltips. Show tenant association in PlatformUserManagement.",
        "priority": "P1",
        "labels": ["platform-ops", "users"],
    },
    {
        "ref": "FOR-016",
        "epic_ref": "EPIC-PLATOPS",
        "summary": "Role-Aware Dashboard Views",
        "description": "Implement default dashboard widgets per platform role: ImplementationQueue for implementation_officer, TenantHealthWidget for customer_success_manager, RevenueWidget for account_manager.",
        "priority": "P2",
        "labels": ["platform-ops", "role-views"],
    },
    {
        "ref": "FOR-017",
        "epic_ref": "EPIC-PLATOPS",
        "summary": "Cleanup + Redirects",
        "description": "Remove deprecated routes and components, add /admin/packages → /platform/packages redirects, mark FounderCockpit and PackageManagementConsole as deprecated, update personas.config.js SYSTEM_PANELS.",
        "priority": "P2",
        "labels": ["platform-ops", "cleanup"],
    },
    # ── Epic: Industry Templates ─────────────────────────────────────────────
    {
        "ref": "FOR-018",
        "epic_ref": "EPIC-INDUSTRY",
        "summary": "Schema / RPC P0 Fixes for Industry Templates",
        "description": "Fix live DB drift: create_institution, create_tenant, update_institution_branding must use canonical tenant_role columns. Fix getProfileFieldTemplates to order by display_order and filter by discipline. Align database.types.ts.",
        "priority": "P0",
        "labels": ["industry-templates", "schema"],
    },
    {
        "ref": "FOR-019",
        "epic_ref": "EPIC-INDUSTRY",
        "summary": "apply_template_pack() Engine",
        "description": "Build the apply_template_pack(tenant_id, discipline) RPC. Backfill template_pack_items. Hook into create_institution. Make idempotent and feature-flagged. Create tenant_template_packs, tenant_profile_fields, tenant_module_overrides tables.",
        "priority": "P0",
        "labels": ["industry-templates", "engine"],
    },
    {
        "ref": "FOR-020",
        "epic_ref": "EPIC-INDUSTRY",
        "summary": "Onboarding to Discipline",
        "description": "Wire DynamicProfileForm into OnboardingWizard for all tenant roles. Render discipline-specific profile fields. Update the profile edit page.",
        "priority": "P1",
        "labels": ["industry-templates", "onboarding"],
    },
    {
        "ref": "FOR-021",
        "epic_ref": "EPIC-INDUSTRY",
        "summary": "Template Studio (Platform Owner)",
        "description": "New /admin/template-studio route with 4 tabs (Discipline Packs, Profile Fields, Module Templates, Discipline Themes). Versioned publish workflow. Permissions via manage_templates.",
        "priority": "P1",
        "labels": ["industry-templates", "studio"],
    },
    {
        "ref": "FOR-022",
        "epic_ref": "EPIC-INDUSTRY",
        "summary": "Module Gating & Industry Bundles",
        "description": "Implement package_disciplines, package_default_roles, tenant_module_overrides. Seed 6 industry bundles. Filter sidebar by tenant discipline. Auto-grant matching bundle at signup.",
        "priority": "P1",
        "labels": ["industry-templates", "bundles"],
    },
    {
        "ref": "FOR-023",
        "epic_ref": "EPIC-INDUSTRY",
        "summary": "Industry Taxonomy Unification",
        "description": "Create disciplines/industries reference tables. Migrate 3 hardcoded lists. Replace free-text profiles.industry and companies.industry with canonical FK dropdowns.",
        "priority": "P2",
        "labels": ["industry-templates", "taxonomy"],
    },
    {
        "ref": "FOR-024",
        "epic_ref": "EPIC-INDUSTRY",
        "summary": "Claim-Safety Cleanup for Industry Templates",
        "description": "Verify competitive differentiator claims with 3–5 competitor admin demos. Document sources. Verify India buyer-psychology and pricing claims before GTM use.",
        "priority": "P2",
        "labels": ["industry-templates", "claim-safety"],
    },
    # ── Epic: Deferred Backlog ───────────────────────────────────────────────
    {
        "ref": "FOR-025",
        "epic_ref": "EPIC-DEFERRED",
        "summary": "Platform-Admin Tooling",
        "description": "Build platform-admin tooling from the deferred list: cross-tenant dashboard, bulk tenant operations, self-service onboarding portal, per-tenant rate limiting, per-tenant feature flags.",
        "priority": "P0",
        "labels": ["deferred", "platform-tooling"],
    },
    {
        "ref": "FOR-026",
        "epic_ref": "EPIC-DEFERRED",
        "summary": "Process & Documentation",
        "description": "Implementation-to-support handoff process, onboarding playbook, broadcast communication tool, cross-tenant issue aggregation.",
        "priority": "P1",
        "labels": ["deferred", "process"],
    },
    {
        "ref": "FOR-027",
        "epic_ref": "EPIC-DEFERRED",
        "summary": "Operational UX Fixes",
        "description": "Approval delegation, mentorship matching UI, cross-module read access, dual-identity UI, viewer/auditor role, module_scope picker, 'who\'s my person' widget.",
        "priority": "P2",
        "labels": ["deferred", "ux"],
    },
    {
        "ref": "FOR-028",
        "epic_ref": "EPIC-DEFERRED",
        "summary": "Pricing Definition Workshop",
        "description": "Pricing numbers were explicitly deferred. Run a separate pricing workshop to set per-seat, bundle, and add-on prices. Build India institutional TCO calculator.",
        "priority": "SEP",
        "labels": ["deferred", "pricing"],
    },
]

SUBTASKS = [
    # P0 structure stories (2 sub-tasks each)
    {"parent_ref": "FOR-001", "summary": "Seed packages and package_features for 3 packages + 3 add-ons", "description": "Insert package rows and package_features mapping from the 16-feature matrix."},
    {"parent_ref": "FOR-001", "summary": "Implement upgrade path validation and bundle discount logic", "description": "Allow Alumni Connect → Complete Campus and Placements → Complete Campus. Block direct Alumni → Placements and all downgrades."},

    {"parent_ref": "FOR-002", "summary": "Update role catalog and permissions for 5 platform roles", "description": "Add platform_owner, platform_admin, implementation_officer, customer_success_manager, account_manager to role_catalog and permission_catalog."},
    {"parent_ref": "FOR-002", "summary": "Add platform role activation thresholds (50 / 200 tenants)", "description": "Document and enforce when CSM and AM roles become active."},

    {"parent_ref": "FOR-003", "summary": "Update tenant role enum and roleLabels.js to 7 roles", "description": "Remove 6 eliminated roles from UI and database enum."},
    {"parent_ref": "FOR-003", "summary": "Implement module_scope JSONB support and scope picker", "description": "Add module_scope field and a UI picker for admin/placement_officer."},

    {"parent_ref": "FOR-004", "summary": "Migrate existing users with deprecated roles", "description": "Map moderator→group_admin, staff/faculty→admin/placement_officer, recruiter→employer, mentor→is_mentor flag, viewer→pending status."},
    {"parent_ref": "FOR-004", "summary": "Add data validation to ensure zero deprecated roles remain", "description": "Query and assert no user has a deprecated tenant_role before Phase 6 enum cleanup."},

    {"parent_ref": "FOR-005", "summary": "Implement group role CRUD and chapter leader mapping", "description": "group_owner, group_admin, group_moderator, member. chapter leader = group_admin on chapter group."},
    {"parent_ref": "FOR-005", "summary": "Implement capability flags and status state machine", "description": "is_mentor, is_mentee, is_event_organizer toggles. pending → approved → rejected."},

    {"parent_ref": "FOR-006", "summary": "Seed feature_catalog with 16 features", "description": "Insert all 16 features and package_features matrix."},
    {"parent_ref": "FOR-006", "summary": "Implement feature gating by tenant entitlement", "description": "Update can_access_feature to use tenant_entitlements/package_features/feature_catalog."},

    {"parent_ref": "FOR-008", "summary": "Phase 1–3: hide deprecated UI, wire permissions, RLS module_scope", "description": "UI hide, permission data, RLS policy updates, scope picker."},
    {"parent_ref": "FOR-008", "summary": "Phase 4–6: package activation, billing, enum cleanup", "description": "Package activation logic, billing integration, safe migration and enum cleanup."},

    # P0 platform ops stories (2 sub-tasks each)
    {"parent_ref": "FOR-010", "summary": "Fix roleLabels.js and navigation for Platform Operations hub", "description": "TENANT_ROLES=7, PLATFORM_ROLES=5; add Platform Operations to sidebarNav.js."},
    {"parent_ref": "FOR-010", "summary": "Create provision_tenant_with_package RPC and update create_tenant/create_institution", "description": "Accept package_key/addon_keys/billing_cycle, seed tenant_entitlements, invite owner as institute_owner."},

    {"parent_ref": "FOR-011", "summary": "Build PlatformDashboard component and stat cards", "description": "MRR, Active %, Churn Risk, Total Tenants, package distribution chart, recent tenants, empty state."},
    {"parent_ref": "FOR-011", "summary": "Create get_platform_dashboard_summary RPC", "description": "Cross-tenant metrics query for the dashboard."},

    {"parent_ref": "FOR-012", "summary": "Build 4-step TenantSetupWizard component", "description": "Institution Details, Package Selection, Owner Invite, Review & Create."},
    {"parent_ref": "FOR-012", "summary": "Add provisionTenantWithPackage API and success state", "description": "Wire the wizard to the backend RPC and show post-creation next steps."},

    # P0 industry stories (2 sub-tasks each)
    {"parent_ref": "FOR-018", "summary": "Fix create_institution/create_tenant/update_institution_branding role columns", "description": "Use canonical tenant_role and tenant_memberships.tenant_role."},
    {"parent_ref": "FOR-018", "summary": "Fix getProfileFieldTemplates display_order and discipline filter", "description": "Align with live DB schema and database.types.ts."},

    {"parent_ref": "FOR-019", "summary": "Backfill template_pack_items for all 6 packs", "description": "Ensure each pack has complete module and profile field items."},
    {"parent_ref": "FOR-019", "summary": "Create apply_template_pack RPC and hook to create_institution", "description": "Idempotent, feature-flagged, creates tenant_template_packs/tenant_profile_fields/tenant_module_overrides."},

    # P0 deferred (1 sub-task)
    {"parent_ref": "FOR-025", "summary": "Build cross-tenant dashboard and bulk tenant operations", "description": "Priority P0 platform-admin tooling."},

    # P1/P2 stories (1 sub-task each)
    {"parent_ref": "FOR-007", "summary": "Implement approved-only billable seat counting", "description": "Count alumni/student only when profile_approval_status = approved."},
    {"parent_ref": "FOR-009", "summary": "Triage 18 deferred items into scheduled stories", "description": "Create child issues for P0–P3 deferred operational items."},
    {"parent_ref": "FOR-013", "summary": "Build tenant list and detail pages with tabs", "description": "Searchable list, detail with Overview/Package/Members/Activity."},
    {"parent_ref": "FOR-014", "summary": "Merge PackageManagementConsole and PackageBuilder", "description": "Catalog/Entitlements/Builder tabs and tenant name search."},
    {"parent_ref": "FOR-015", "summary": "Fix PlatformUserManagement role selectors and tooltips", "description": "All 5 platform + 7 tenant roles with descriptions."},
    {"parent_ref": "FOR-016", "summary": "Implement role-aware dashboard widgets", "description": "ImplementationQueue, TenantHealthWidget, RevenueWidget."},
    {"parent_ref": "FOR-017", "summary": "Add redirects and deprecation markers", "description": "Remove Hub 7, add /admin/* → /platform/* redirects."},
    {"parent_ref": "FOR-020", "summary": "Wire DynamicProfileForm into OnboardingWizard", "description": "Discipline-specific fields for all tenant roles."},
    {"parent_ref": "FOR-021", "summary": "Build Template Studio 4-tab UI", "description": "Packs, Profile Fields, Modules, Themes with versioned publish."},
    {"parent_ref": "FOR-022", "summary": "Seed 6 industry bundles and module gating", "description": "package_default_roles, package_disciplines, sidebar gating."},
    {"parent_ref": "FOR-023", "summary": "Create disciplines table and migrate hardcoded lists", "description": "Canonical taxonomy + FK dropdowns."},
    {"parent_ref": "FOR-024", "summary": "Verify and document competitive claims", "description": "3–5 competitor admin demos, source list, claim-safety cleanup."},
    {"parent_ref": "FOR-026", "summary": "Define handoff process and onboarding playbook", "description": "Process + documentation deferred items."},
    {"parent_ref": "FOR-027", "summary": "Implement P2 operational UX fixes", "description": "Approval delegation, mentorship matching, module_scope picker, etc."},
    {"parent_ref": "FOR-028", "summary": "Run pricing workshop and define TCO calculator", "description": "Separate pricing phase with India institutional buyer lens."},
]

TASKS_BUGS = [
    {
        "ref": "BUG-001",
        "type": ISSUE_TYPE_BUG,
        "summary": "create_institution/create_tenant reference non-existent role columns",
        "description": "Live DB drift: functions reference profiles.role / tenant_memberships.role which no longer exist. Blocks self-serve institution signup and template engine.",
        "priority": "P0",
        "labels": ["db-drift", "industry-templates"],
        "epic_ref": "EPIC-INDUSTRY",
    },
    {
        "ref": "BUG-002",
        "type": ISSUE_TYPE_BUG,
        "summary": "getProfileFieldTemplates orders by sort_order but DB has display_order",
        "description": "database.types.ts vs live schema mismatch. Profile field templates won't render.",
        "priority": "P0",
        "labels": ["db-drift", "industry-templates"],
        "epic_ref": "EPIC-INDUSTRY",
    },
    {
        "ref": "BUG-003",
        "type": ISSUE_TYPE_BUG,
        "summary": "create_tenant/create_institution do not seed tenant_entitlements",
        "description": "Package selection currently does not create entitlements, so package gating has no effect.",
        "priority": "P0",
        "labels": ["platform-ops", "entitlements"],
        "epic_ref": "EPIC-PLATOPS",
    },
    {
        "ref": "BUG-004",
        "type": ISSUE_TYPE_BUG,
        "summary": "Platform admin UX requires 20 steps across 3 hidden pages",
        "description": "Tenant creation + package assignment is currently a 20-step, 3-hidden-page flow with stale role lists and raw UUID input.",
        "priority": "P0",
        "labels": ["platform-ops", "ux"],
        "epic_ref": "EPIC-PLATOPS",
    },
    {
        "ref": "TASK-001",
        "type": ISSUE_TYPE_TASK,
        "summary": "Run db_health_check.sql after every migration",
        "description": "Verify legacy role columns, RLS policies, anon grants, and other invariants before and after schema changes.",
        "priority": "P1",
        "labels": ["qa", "health-check"],
        "epic_ref": "EPIC-STRUCTURE",
    },
    # ── 18 Deferred Operational Items (triage under FOR-009 / EPIC-DEFERRED) ──
    {
        "ref": "DEF-001",
        "type": ISSUE_TYPE_TASK,
        "summary": "Approval delegation (admin can approve within module scope)",
        "description": "Operational: allow an admin to approve users within their assigned module_scope (e.g., dept-level admin).",
        "priority": "P2",
        "labels": ["deferred", "operational", "approval"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-002",
        "type": ISSUE_TYPE_TASK,
        "summary": "Mentorship matching UI for admin",
        "description": "Operational: build an admin-facing UI to match mentors and mentees using is_mentor/is_mentee flags.",
        "priority": "P2",
        "labels": ["deferred", "operational", "mentorship"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-003",
        "type": ISSUE_TYPE_TASK,
        "summary": "Cross-module read access for admin/placement_officer",
        "description": "Operational: permission refinement to grant read-only cross-module access to admin/placement_officer outside their primary module_scope.",
        "priority": "P3",
        "labels": ["deferred", "operational", "permissions"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-004",
        "type": ISSUE_TYPE_TASK,
        "summary": "Dual-identity (alumni + employer on one profile)",
        "description": "Operational: UI support for a single profile to hold both alumni and employer identities and switch context.",
        "priority": "P3",
        "labels": ["deferred", "operational", "identity"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-005",
        "type": ISSUE_TYPE_TASK,
        "summary": "Viewer/auditor role for NAAC accreditation",
        "description": "Operational: decide whether to introduce a dedicated read-only viewer/auditor role or continue using scoped admin for accreditation access.",
        "priority": "P3",
        "labels": ["deferred", "operational", "accreditation"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-006",
        "type": ISSUE_TYPE_TASK,
        "summary": "module_scope picker UI (checkboxes/dropdowns)",
        "description": "Operational: build a UI component for tenant_admin to assign module_scope to roles (alumni, placements, dept, etc.).",
        "priority": "P3",
        "labels": ["deferred", "operational", "module-scope"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-007",
        "type": ISSUE_TYPE_TASK,
        "summary": "Who's my person dashboard widget",
        "description": "Operational: tenant dashboard widget showing the assigned implementation_officer / customer_success_manager / account_manager.",
        "priority": "P3",
        "labels": ["deferred", "operational", "dashboard"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-008",
        "type": ISSUE_TYPE_TASK,
        "summary": "Billing-for-ghosts fix (bill only approved)",
        "description": "Operational: ensure only approved alumni and students are counted as billable seats; pending/rejected users are excluded. (Implementation is Phase 5.)",
        "priority": "P1",
        "labels": ["deferred", "operational", "billing"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-009",
        "type": ISSUE_TYPE_TASK,
        "summary": "Platform-level dashboard (cross-tenant health)",
        "description": "Platform tooling: cross-tenant health dashboard for platform_admin. Needed at 500-tenant scale.",
        "priority": "P0",
        "labels": ["deferred", "platform-tooling", "dashboard"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-010",
        "type": ISSUE_TYPE_TASK,
        "summary": "Bulk tenant operations console",
        "description": "Platform tooling: console for platform_admin to suspend, message, or modify settings across multiple tenants at once.",
        "priority": "P0",
        "labels": ["deferred", "platform-tooling", "bulk-ops"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-011",
        "type": ISSUE_TYPE_TASK,
        "summary": "Per-tenant rate limiting",
        "description": "Platform tooling: infrastructure-level rate limiting scoped to individual tenants to prevent noisy-neighbor issues.",
        "priority": "P1",
        "labels": ["deferred", "platform-tooling", "infrastructure"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-012",
        "type": ISSUE_TYPE_TASK,
        "summary": "Self-service onboarding portal",
        "description": "Platform tooling: self-service onboarding portal for implementation_officer to provision and hand off tenants without engineering involvement.",
        "priority": "P0",
        "labels": ["deferred", "platform-tooling", "onboarding"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-013",
        "type": ISSUE_TYPE_TASK,
        "summary": "Per-tenant feature flags",
        "description": "Platform tooling: allow platform_admin to enable/disable product features per tenant using tenant_entitlements/tenant_feature_flags.",
        "priority": "P1",
        "labels": ["deferred", "platform-tooling", "feature-flags"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-014",
        "type": ISSUE_TYPE_TASK,
        "summary": "Implementation-to-support handoff process",
        "description": "Process: define and document the handoff from implementation_officer to customer_success_manager after tenant go-live.",
        "priority": "P1",
        "labels": ["deferred", "process", "handoff"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-015",
        "type": ISSUE_TYPE_TASK,
        "summary": "Onboarding playbook and documentation",
        "description": "Content: write onboarding playbooks for implementation_officer and tenant_admin covering package selection, role setup, and go-live.",
        "priority": "P1",
        "labels": ["deferred", "content", "documentation"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-016",
        "type": ISSUE_TYPE_TASK,
        "summary": "Cross-tenant issue aggregation",
        "description": "Platform tooling: aggregate support tickets and health alerts across tenants for platform_admin and customer_success_manager.",
        "priority": "P2",
        "labels": ["deferred", "platform-tooling", "support"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-017",
        "type": ISSUE_TYPE_TASK,
        "summary": "Tenant communication/broadcast system",
        "description": "Platform tooling: broadcast announcements and maintenance notices to selected tenants or all tenants.",
        "priority": "P2",
        "labels": ["deferred", "platform-tooling", "communication"],
        "epic_ref": "EPIC-DEFERRED",
    },
    {
        "ref": "DEF-018",
        "type": ISSUE_TYPE_TASK,
        "summary": "Pricing numbers",
        "description": "Pricing: run a dedicated pricing workshop to define seat-based pricing, bundle discounts, add-on pricing, and TCO calculator.",
        "priority": "SEP",
        "labels": ["deferred", "pricing", "tco"],
        "epic_ref": "EPIC-DEFERRED",
    },
]

LINKS = [
    # Schema/RPC fixes must come before anything that creates tenants or uses packages
    ("FOR-018", "FOR-019", "blocks"),
    ("FOR-018", "FOR-012", "blocks"),
    ("FOR-018", "FOR-001", "blocks"),
    ("FOR-018", "FOR-020", "blocks"),
    ("FOR-018", "FOR-022", "blocks"),

    # Role model must exist before platform ops and feature gating
    ("FOR-002", "FOR-010", "blocks"),
    ("FOR-003", "FOR-010", "blocks"),
    ("FOR-004", "FOR-010", "blocks"),
    ("FOR-006", "FOR-012", "blocks"),
    ("FOR-006", "FOR-007", "blocks"),

    # Foundation blocks dashboard/wizard and downstream platform ops
    ("FOR-010", "FOR-011", "blocks"),
    ("FOR-010", "FOR-012", "blocks"),
    ("FOR-010", "FOR-014", "blocks"),
    ("FOR-010", "FOR-015", "blocks"),

    # Wizard blocks list/detail
    ("FOR-012", "FOR-013", "blocks"),

    # Packages and bundles relate
    ("FOR-001", "FOR-022", "relates to"),
    ("FOR-007", "FOR-028", "relates to"),
    ("FOR-005", "FOR-009", "relates to"),

    # FOR-009 triages all 18 deferred operational items
    ("DEF-001", "FOR-009", "relates to"),
    ("DEF-002", "FOR-009", "relates to"),
    ("DEF-003", "FOR-009", "relates to"),
    ("DEF-004", "FOR-009", "relates to"),
    ("DEF-005", "FOR-009", "relates to"),
    ("DEF-006", "FOR-009", "relates to"),
    ("DEF-007", "FOR-009", "relates to"),
    ("DEF-008", "FOR-009", "relates to"),
    ("DEF-009", "FOR-009", "relates to"),
    ("DEF-010", "FOR-009", "relates to"),
    ("DEF-011", "FOR-009", "relates to"),
    ("DEF-012", "FOR-009", "relates to"),
    ("DEF-013", "FOR-009", "relates to"),
    ("DEF-014", "FOR-009", "relates to"),
    ("DEF-015", "FOR-009", "relates to"),
    ("DEF-016", "FOR-009", "relates to"),
    ("DEF-017", "FOR-009", "relates to"),
    ("DEF-018", "FOR-009", "relates to"),
]


# ── Runner ──────────────────────────────────────────────────────────────────
def load_credentials() -> tuple:
    if not CRED_PATH.exists():
        raise FileNotFoundError(f"Credentials file not found: {CRED_PATH}")
    with open(CRED_PATH, "r", encoding="utf-8") as f:
        lines = [l.strip() for l in f if l.strip()]
    if len(lines) < 2:
        raise ValueError("Credentials file must contain email on line 1 and token on line 2")
    return lines[0], lines[1]


def create_issue(session: requests.Session, payload: dict) -> dict:
    """Create a single Jira issue with retries. Returns the created issue JSON."""
    url = f"{BASE_URL}/issue"
    for attempt in range(3):
        try:
            r = session.post(url, json=payload, timeout=30)
            if r.status_code == 201:
                return r.json()
            if r.status_code == 429:
                wait = int(r.headers.get("Retry-After", 5))
                time.sleep(wait)
                continue
            print(f"HTTP {r.status_code}: {r.text[:200]}", file=sys.stderr)
            break
        except requests.RequestException as e:
            print(f"Request error: {e}", file=sys.stderr)
            time.sleep(2)
    return None


def create_link(session: requests.Session, payload: dict) -> bool:
    url = f"{BASE_URL}/issueLink"
    for attempt in range(3):
        try:
            r = session.post(url, json=payload, timeout=30)
            if r.status_code == 201:
                return True
            if r.status_code == 429:
                wait = int(r.headers.get("Retry-After", 5))
                time.sleep(wait)
                continue
            print(f"Link HTTP {r.status_code}: {r.text[:200]}", file=sys.stderr)
            break
        except requests.RequestException as e:
            print(f"Link request error: {e}", file=sys.stderr)
            time.sleep(2)
    return False


def build_issue_payload(item: dict, issue_type: str, ref_to_key: dict) -> dict:
    """Build Jira create payload for an issue item."""
    fields = {
        "project": {"key": PROJECT_KEY},
        "summary": item["summary"],
        "description": adf_text(item["description"]),
        "issuetype": {"id": issue_type},
        "labels": item.get("labels", []),
    }
    if "priority" in item:
        fields["priority"] = {"name": PRIORITY[item["priority"]]}

    # Epic
    if issue_type == ISSUE_TYPE_EPIC:
        fields[CUSTOMFIELD_EPIC_NAME] = item["epic_name"]

    # Story -> Epic link
    if issue_type == ISSUE_TYPE_STORY and item.get("epic_ref"):
        fields[CUSTOMFIELD_EPIC_LINK] = ref_to_key[item["epic_ref"]]

    # Sub-task -> parent
    if issue_type == ISSUE_TYPE_SUBTASK and item.get("parent_ref"):
        fields["parent"] = {"key": ref_to_key[item["parent_ref"]]}

    # Task/Bug -> Epic link if provided
    if issue_type in (ISSUE_TYPE_TASK, ISSUE_TYPE_BUG) and item.get("epic_ref"):
        fields[CUSTOMFIELD_EPIC_LINK] = ref_to_key[item["epic_ref"]]

    return {"fields": fields}


def main():
    email, token = load_credentials()
    session = requests.Session()
    session.auth = (email, token)
    session.headers.update({"Content-Type": "application/json"})

    ref_to_key = {}
    created_log = []

    # 1. Create epics
    print("Creating epics...")
    for epic in EPICS:
        payload = build_issue_payload(epic, ISSUE_TYPE_EPIC, ref_to_key)
        result = create_issue(session, payload)
        if result:
            ref_to_key[epic["ref"]] = result["key"]
            created_log.append({"ref": epic["ref"], "key": result["key"], "summary": epic["summary"], "type": "Epic"})
            print(f"  {result['key']}: {epic['summary']}")
        else:
            print(f"  FAILED: {epic['summary']}", file=sys.stderr)
        time.sleep(0.6)

    # 2. Create stories
    print("Creating stories...")
    for story in STORIES:
        payload = build_issue_payload(story, ISSUE_TYPE_STORY, ref_to_key)
        result = create_issue(session, payload)
        if result:
            ref_to_key[story["ref"]] = result["key"]
            created_log.append({"ref": story["ref"], "key": result["key"], "summary": story["summary"], "type": "Story"})
            print(f"  {result['key']}: {story['summary']}")
        else:
            print(f"  FAILED: {story['summary']}", file=sys.stderr)
        time.sleep(0.6)

    # 3. Create sub-tasks
    print("Creating sub-tasks...")
    for sub in SUBTASKS:
        payload = build_issue_payload(sub, ISSUE_TYPE_SUBTASK, ref_to_key)
        # Add priority to sub-task (Jira allows it)
        payload["fields"]["priority"] = {"name": PRIORITY["P0"] if sub["parent_ref"] in [
            "FOR-001","FOR-002","FOR-003","FOR-004","FOR-005","FOR-006","FOR-008",
            "FOR-010","FOR-011","FOR-012","FOR-018","FOR-019","FOR-025"
        ] else PRIORITY["P1"]}
        result = create_issue(session, payload)
        if result:
            ref_to_key[sub["parent_ref"] + "-" + sub["summary"]] = result["key"]
            created_log.append({"ref": sub["parent_ref"] + "-" + sub["summary"], "key": result["key"], "summary": sub["summary"], "type": "Sub-task"})
            print(f"  {result['key']}: {sub['summary']}")
        else:
            print(f"  FAILED: {sub['summary']}", file=sys.stderr)
        time.sleep(0.6)

    # 4. Create tasks/bugs
    print("Creating tasks/bugs...")
    for item in TASKS_BUGS:
        payload = build_issue_payload(item, item["type"], ref_to_key)
        result = create_issue(session, payload)
        if result:
            ref_to_key[item["ref"]] = result["key"]
            created_log.append({"ref": item["ref"], "key": result["key"], "summary": item["summary"], "type": "Bug" if item["type"] == ISSUE_TYPE_BUG else "Task"})
            print(f"  {result['key']}: {item['summary']}")
        else:
            print(f"  FAILED: {item['summary']}", file=sys.stderr)
        time.sleep(0.6)

    # 5. Create links
    print("Creating issue links...")
    for source_ref, target_ref, link_type in LINKS:
        if source_ref not in ref_to_key or target_ref not in ref_to_key:
            print(f"  SKIP link: {source_ref} -> {target_ref} (missing key)", file=sys.stderr)
            continue
        payload = {
            "type": {"name": link_type.capitalize() if link_type != "relates to" else "Relates"},
            "inwardIssue": {"key": ref_to_key[target_ref]},
            "outwardIssue": {"key": ref_to_key[source_ref]},
        }
        if link_type == "blocks":
            # inward = target is blocked by source
            payload["inwardIssue"] = {"key": ref_to_key[target_ref]}
            payload["outwardIssue"] = {"key": ref_to_key[source_ref]}
        ok = create_link(session, payload)
        if ok:
            print(f"  {source_ref} {link_type} {target_ref}")
        else:
            print(f"  FAILED link: {source_ref} {link_type} {target_ref}", file=sys.stderr)
        time.sleep(0.3)

    # 6. Save log
    with open(OUT_LOG, "w", encoding="utf-8") as f:
        json.dump(created_log, f, indent=2)
    print(f"\nCreated {len(created_log)} issues. Log written to {OUT_LOG}")


if __name__ == "__main__":
    main()
