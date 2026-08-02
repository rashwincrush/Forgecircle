#!/usr/bin/env python3
"""Generate the ForgeCircle 13-role x module/feature matrix from canonical source.

Sources used:
- supabase/seed.sql (role_catalog, permission_catalog, role_permissions)
- supabase/migrations/20260731_100000_v1_add_missing_platform_roles.sql
- supabase/migrations_legacy_archived/20260802_000001_v1_add_platform_support_role.sql
- supabase/migrations/20260730_413600_v1_platform_settings_permission.sql
- supabase/migrations_legacy_archived/20260728_000001_add_admin_console_to_institute_owner.sql
- apps/web/src/navigation/sidebarNav.js
- apps/web/src/utils/capabilityAdapter.js
- apps/web/src/utils/legacyPermissionAdapter.js
- apps/web/src/utils/roleLabels.js
- apps/reports/b2f-traceability-2026-07-29-feature-catalog.json

Outputs:
- 01_README.md
- 02_role_module_summary.md
- 03_role_detailed_breakdown.md
- 04_cross_functional_matrix.md
- role_feature_matrix.json
- role_feature_matrix.csv
"""
import os
import re
import ast
import json
import csv
from collections import defaultdict
from datetime import datetime

REPO = os.getcwd()
OUT_DIR = os.path.join(REPO, "apps", "reports", "role_feature_matrix_2026-07-31")

TENANT_ROLES = [
    "student", "alumni", "employer", "placement_officer",
    "admin", "tenant_admin", "institute_owner",
]
PLATFORM_ROLES = [
    "platform_owner", "platform_admin", "customer_success_manager",
    "account_manager", "implementation_officer", "platform_support",
]
ALL_ROLES = PLATFORM_ROLES + TENANT_ROLES

ROLE_LABELS = {
    "student": "Student",
    "alumni": "Alumni",
    "employer": "Employer",
    "placement_officer": "Placement Officer",
    "admin": "Program Admin",
    "tenant_admin": "Institute Admin",
    "institute_owner": "Institute Owner",
    "platform_owner": "Platform Owner",
    "platform_admin": "Platform Admin",
    "customer_success_manager": "CSM",
    "account_manager": "AM",
    "implementation_officer": "IO",
    "platform_support": "Platform Support",
}

ROLE_ABBREVIATIONS = {
    "student": "STU", "alumni": "ALU", "employer": "EMP",
    "placement_officer": "PO", "admin": "PA", "tenant_admin": "IA",
    "institute_owner": "IOW", "platform_owner": "PO-P", "platform_admin": "PA-P",
    "customer_success_manager": "CSM", "account_manager": "AM",
    "implementation_officer": "IO-P", "platform_support": "PS",
}

HOME_PATHS = {
    "platform_owner": "/super-admin-dashboard",
    "platform_admin": "/super-admin-dashboard",
    "institute_owner": "/super-admin-dashboard",
    "customer_success_manager": "/admin-dashboard",
    "account_manager": "/admin-dashboard",
    "implementation_officer": "/admin-dashboard",
    "tenant_admin": "/admin-dashboard",
    "admin": "/admin-dashboard",
    "platform_support": "/admin/support",
    "placement_officer": "/placement-dashboard",
    "employer": "/employer-dashboard",
    "student": "/student-dashboard",
    "alumni": "/alumni-dashboard",
}

# Capability constants (from capabilityAdapter.js)
ADMIN_CONSOLE_PERMISSIONS = ["admin.console.access", "platform.tenants.manage", "tenant.members.manage"]
SUPER_ADMIN_PERMISSIONS = ["platform.tenants.manage", "platform.users.invite"]
PLACEMENT_STAFF_PERMISSIONS = ["tenant.placement.manage", "placement.manage"]
TENANT_MANAGE_PERMISSIONS = ["tenant.members.manage", "tenant.members.assign_admin"]
PLATFORM_SUPPORT_PERMISSIONS = ["platform.support.access", "platform.impersonation.start"]
DATA_UPLOAD_PERMISSIONS = ["data.upload"]
DATA_DOWNLOAD_PERMISSIONS = ["data.download"]
DATA_EXPORT_PERMISSIONS = ["data.export"]
DATA_IMPORT_PERMISSIONS = ["data.import"]

# Legacy frontend capability strings -> canonical permissions (from legacyPermissionAdapter.js)
LEGACY_PERMISSION_MAP = {
    "access:dashboard": lambda perms: len(perms) > 0,
    "access:profile_settings": ["profile.settings.access"],
    "access:all": ["admin.console.access", "admin.console.manage_settings", "platform.tenants.manage",
                   "tenant.settings.manage", "tenant.members.manage", "tenant.placement.manage"],
    "manage_settings": ["admin.console.manage_settings", "tenant.settings.manage", "platform.tenants.manage"],
    "view:feedback_reports": ["tenant.content.moderate", "platform.tenants.manage"],
    "request:mentorship": ["mentorship.request"],
    "view:alumni_directory": ["directory.alumni.view"],
    "access:events": ["events.access"],
    "events:create": ["events.create"],
    "access:groups": ["groups.access"],
    "apply:jobs": ["jobs.apply"],
    "post:jobs": ["jobs.post"],
    "view:job_applications": ["job_applications.view"],
    "view:jobs": ["jobs.view"],
    "message:users": ["messaging.send"],
    "manage:company_crm": ["company.crm.manage"],
    "manage:placement_drives": ["placement_drives.manage"],
    "view:placement_reports": ["placement_reports.view"],
    "manage:company_profile": ["company.profile.manage"],
    "access:news": ["news.access"],
}


def has_permission(perms, permission):
    if not permission:
        return True
    mapping = LEGACY_PERMISSION_MAP.get(permission)
    if mapping is not None:
        if callable(mapping):
            return mapping(perms)
        return any(p in perms for p in mapping)
    return permission in perms


def has_any_permission(perms, required):
    return any(has_permission(perms, p) for p in required)


def can_access_admin_console(perms): return has_any_permission(perms, ADMIN_CONSOLE_PERMISSIONS)
def can_perform_super_admin(perms): return has_any_permission(perms, SUPER_ADMIN_PERMISSIONS)
def can_manage_placement(perms): return has_any_permission(perms, PLACEMENT_STAFF_PERMISSIONS)
def can_manage_tenants(perms): return has_permission(perms, "platform.tenants.manage")
def is_platform_level(perms): return has_any_permission(perms, ["platform.tenants.manage", "platform.users.invite", "platform.packages.manage"])
def is_platform_support(perms): return has_permission(perms, "platform.support.access")
def can_manage_tenant_members(perms): return has_any_permission(perms, TENANT_MANAGE_PERMISSIONS)
def can_invite_platform_users(perms): return has_permission(perms, "platform.users.invite")
def can_start_view_as(perms): return has_any_permission(perms, ["platform.impersonation.start", "platform.tenants.manage"])
def can_upload_data(perms, preview=False): return not preview and has_any_permission(perms, DATA_UPLOAD_PERMISSIONS)
def can_download_data(perms, preview=False): return not preview and has_any_permission(perms, DATA_DOWNLOAD_PERMISSIONS)
def can_export_data(perms, preview=False): return not preview and has_any_permission(perms, DATA_EXPORT_PERMISSIONS)
def can_import_data(perms, preview=False): return not preview and has_any_permission(perms, DATA_IMPORT_PERMISSIONS)
def is_admin_level_user(perms): return has_any_permission(perms, ADMIN_CONSOLE_PERMISSIONS + SUPER_ADMIN_PERMISSIONS)


def is_employer(role): return role == "employer"
def is_student(role): return role == "student"
def is_alumni(role): return role == "alumni"


def parse_seed():
    with open(os.path.join(REPO, "supabase", "seed.sql"), "r") as f:
        seed = f.read()

    role_re = re.compile(
        r"INSERT INTO public\.role_catalog VALUES \('([^']+)', '([^']+)', '([^']+)', '([^']+)', '([^']+)', "
        r"([^,]+), ([^,]+), ([^,]+), ([^,]+), '([^']+)', '([^']+)'\);"
    )
    roles = {}
    for m in role_re.finditer(seed):
        rid, name, display, desc, layer, is_plat, is_ten, is_per, prio, _, _ = m.groups()
        roles[rid] = {
            "id": rid, "name": name, "display_name": display,
            "layer": layer, "is_platform": is_plat.strip() == "true",
            "is_tenant": is_ten.strip() == "true", "priority": int(prio),
        }

    perm_re = re.compile(
        r"INSERT INTO public\.permission_catalog VALUES \('([^']+)', '([^']+)', '([^']+)', '([^']+)', ([^,]+), '([^']+)'\);"
    )
    perms = {}
    for m in perm_re.finditer(seed):
        pid, name, display, desc, is_plat, _ = m.groups()
        perms[pid] = {"id": pid, "name": name, "display_name": display,
                      "is_platform_level": is_plat.strip() == "true"}

    rp_re = re.compile(
        r"INSERT INTO public\.role_permissions VALUES \('([^']+)', '([^']+)', '([^']+)', '([^']+)', '([^']+)'\);"
    )
    role_to_perm_ids = defaultdict(list)
    for m in rp_re.finditer(seed):
        _, rid, pid, _, _ = m.groups()
        if rid in roles and pid in perms:
            role_to_perm_ids[rid].append(pid)

    role_to_perms = {}
    for rid, pids in role_to_perm_ids.items():
        role_to_perms[roles[rid]["name"]] = sorted({perms[pid]["name"] for pid in pids})

    return roles, perms, role_to_perms


def apply_migration_perms(role_to_perms):
    # 20260731_100000: customer_success_manager, account_manager
    mig_path = os.path.join(REPO, "supabase", "migrations", "20260731_100000_v1_add_missing_platform_roles.sql")
    if os.path.exists(mig_path):
        with open(mig_path) as f:
            mig = f.read()
        for m in re.finditer(r"WHERE rc\.name = '([^']+)'\s+AND pc\.name IN \(([^)]+)\)", mig, re.DOTALL):
            role, perm_block = m.group(1), m.group(2)
            for p in re.findall(r"'([\w.]+)'", perm_block):
                role_to_perms.setdefault(role, []).append(p)

    # 20260802_000001: platform_support (two separate INSERT statements, not IN (...))
    mig_path = os.path.join(REPO, "supabase", "migrations_legacy_archived", "20260802_000001_v1_add_platform_support_role.sql")
    if os.path.exists(mig_path):
        with open(mig_path) as f:
            mig = f.read()
        for m in re.finditer(r"WHERE rc\.name = 'platform_support'\s+AND pc\.name = '([^']+)'", mig):
            role_to_perms.setdefault("platform_support", []).append(m.group(1))

    # 20260730_413600: platform.settings.manage -> platform_owner, platform_admin, implementation_officer
    mig_path = os.path.join(REPO, "supabase", "migrations", "20260730_413600_v1_platform_settings_permission.sql")
    if os.path.exists(mig_path):
        with open(mig_path) as f:
            mig = f.read()
        if "platform.settings.manage" in mig:
            for role in ["platform_owner", "platform_admin", "implementation_officer"]:
                role_to_perms.setdefault(role, []).append("platform.settings.manage")

    # 20260728_000001: admin.console.access -> institute_owner
    mig_path = os.path.join(REPO, "supabase", "migrations_legacy_archived", "20260728_000001_add_admin_console_to_institute_owner.sql")
    if os.path.exists(mig_path):
        with open(mig_path) as f:
            mig = f.read()
        if "admin.console.access" in mig and "institute_owner" in mig:
            role_to_perms.setdefault("institute_owner", []).append("admin.console.access")

    # Add dashboard access to all canonical roles
    for role in ALL_ROLES:
        role_to_perms.setdefault(role, []).append("access:dashboard")

    # Deduplicate and sort
    for role in role_to_perms:
        role_to_perms[role] = sorted(set(role_to_perms[role]))
    return role_to_perms


def build_role_permissions():
    _, _, role_to_perms = parse_seed()
    role_to_perms = apply_migration_perms(role_to_perms)
    return role_to_perms


def parse_sidebar():
    with open(os.path.join(REPO, "apps", "web", "src", "navigation", "sidebarNav.js")) as f:
        src = f.read()
    src = re.sub(r"/\*.*?\*/", "", src, flags=re.DOTALL)
    src = re.sub(r"//.*", "", src)
    m = re.search(r"export const NAV_GROUPS = (\[.*?\]);", src, re.DOTALL)
    block = m.group(1)
    block = re.sub(r"\b[A-Za-z_][A-Za-z0-9_]*Icon\b", "None", block)
    block = re.sub(r"([{,\[\s])([a-zA-Z_][a-zA-Z0-9_]*)\s*:", r'\1"\2":', block)
    block = block.replace("null", "None")
    block = block.replace("true", "True").replace("false", "False")
    block = re.sub(r",(\s*[\]\}])", r"\1", block)
    return ast.literal_eval(block)


def build_context(role, perms):
    return {
        "role": role,
        "permissions": perms,
        "isAdmin": is_admin_level_user(perms),
        "isAdminLike": can_access_admin_console(perms),
        "isSuperAdmin": can_perform_super_admin(perms),
        "isPlatformLevel": is_platform_level(perms),
        "isPlatformSupport": is_platform_support(perms),
        "hasTenantRole": role in TENANT_ROLES and role != "student",
        "isPlacementStaff": can_manage_placement(perms),
        "plan": "complete_campus",
        "featureFlags": {},
        "featureAccess": {},
        "hasPermission": lambda perm: has_permission(perms, perm),
    }


def filter_nav_item(item, ctx):
    role = ctx["role"]
    path = item.get("path", "")
    if is_employer(role) and path == "/directory":
        return False
    if path.startswith("/alumni-giving") and not (is_alumni(role) or ctx["isAdminLike"]):
        return False
    if path.startswith("/placement/") and not (is_student(role) or is_alumni(role)):
        return False
    if item.get("employerOnly") and not is_employer(role):
        return False
    if item.get("employerHidden") and is_employer(role):
        return False
    if item.get("platformOnly") and not ctx["isPlatformLevel"]:
        return False
    if item.get("platformSupportOnly") and not ctx["isPlatformSupport"]:
        return False
    if item.get("tenantScoped") and ctx["isPlatformLevel"] and not ctx["hasTenantRole"]:
        return False
    # feature flags / plan gates assumed all-true for capability matrix
    if item.get("adminOnly"):
        if not ctx["isAdmin"]:
            return False
        if item.get("superAdminOnly") and not ctx["isSuperAdmin"]:
            return False
    if item.get("placementOnly") and not ctx["isPlacementStaff"]:
        return False
    return ctx["hasPermission"](item.get("permission"))


def filter_nav_groups(groups, ctx):
    role = ctx["role"]
    if role == "placement_officer":
        groups = [g for g in groups if g["id"] in {"home", "placement", "communities"}]
    if role == "platform_support":
        groups = [g for g in groups if g["id"] in {"home", "platform-support"}]
    result = []
    for g in groups:
        if g.get("adminOnly") and not ctx["isAdmin"]:
            continue
        if g.get("superAdminOnly") and not ctx["isSuperAdmin"]:
            continue
        if g.get("placementOnly") and not ctx["isPlacementStaff"]:
            continue
        if g.get("employerOnly") and role != "employer":
            continue
        if g.get("employerHidden") and role == "employer":
            continue
        if g.get("platformOnly") and not ctx["isPlatformLevel"]:
            continue
        if g.get("platformSupportOnly") and not ctx["isPlatformSupport"]:
            continue
        if g.get("tenantScoped") and ctx["isPlatformLevel"] and not ctx["hasTenantRole"]:
            continue
        items = [it for it in g.get("items", []) if filter_nav_item(it, ctx)]
        if not items:
            continue
        result.append({**g, "items": items})
    return result


MODULE_ORDER = [
    "dashboard", "directory_enabled", "jobs_enabled", "companies_enabled",
    "placements_enabled", "outcome_evidence_center_enabled", "mentorship_enabled",
    "events_enabled", "groups_enabled", "alumni_giving_enabled", "messaging_enabled",
    "news_enabled", "notifications_enabled", "profile_enabled", "privacy_center_enabled",
    "support_assistant_enabled", "admin_console_enabled", "platform_operations", "i18n",
]

MODULE_LABELS = {
    "dashboard": "Home / Dashboard",
    "directory_enabled": "Directory",
    "jobs_enabled": "Jobs & Opportunities",
    "companies_enabled": "Companies",
    "placements_enabled": "Placements",
    "outcome_evidence_center_enabled": "Outcome Evidence Center",
    "mentorship_enabled": "Mentorship",
    "events_enabled": "Events",
    "groups_enabled": "Groups",
    "alumni_giving_enabled": "Alumni Giving",
    "messaging_enabled": "Messaging",
    "news_enabled": "News",
    "notifications_enabled": "Notifications",
    "profile_enabled": "Profile",
    "privacy_center_enabled": "Privacy Center",
    "support_assistant_enabled": "Support Console",
    "admin_console_enabled": "Admin Console",
    "platform_operations": "Platform Operations",
    "i18n": "Internationalization (i18n)",
}

# Permission rules to decide module and sub-feature access.
# view: any of these grants read/list access.
# manage: any of these grants create/edit/admin access.
MODULE_PERM_RULES = {
    "dashboard": {"view": ["access:dashboard"], "manage": []},
    "directory_enabled": {"view": ["directory.alumni.view"], "manage": []},
    "jobs_enabled": {
        "view": ["jobs.view", "jobs.apply"],
        "manage": ["jobs.post", "jobs.manage"],
    },
    "companies_enabled": {
        "view": ["company.profile.manage", "company.crm.manage"],
        "manage": ["company.profile.manage", "company.crm.manage"],
    },
    "placements_enabled": {
        "view": ["placement_drives.manage", "placement_reports.view", "tenant.placement.manage"],
        "manage": ["placement_drives.manage", "tenant.placement.manage"],
    },
    "outcome_evidence_center_enabled": {
        "view": ["placement_reports.view", "tenant.placement.manage"],
        "manage": [],
    },
    "mentorship_enabled": {
        "view": ["mentorship.request", "mentorship.manage"],
        "manage": ["mentorship.manage"],
    },
    "events_enabled": {
        "view": ["events.access"],
        "manage": ["events.create", "tenant.content.moderate", "admin.console.access"],
    },
    "groups_enabled": {
        "view": ["groups.access"],
        "manage": ["tenant.content.moderate", "admin.console.access"],
    },
    "alumni_giving_enabled": {
        "view": ["alumni_giving.access", "profile.settings.access"],
        "manage": ["alumni_giving.access", "admin.console.access"],
    },
    "messaging_enabled": {
        "view": ["messaging.send"],
        "manage": [],
    },
    "news_enabled": {
        "view": ["news.access"],
        "manage": ["admin.console.access", "tenant.content.moderate"],
    },
    "notifications_enabled": {
        "view": ["notifications.access", "profile.settings.access"],
        "manage": ["admin.console.access"],
    },
    "profile_enabled": {
        "view": ["profile.settings.access"],
        "manage": [],
    },
    "privacy_center_enabled": {
        "view": ["profile.settings.access"],
        "manage": ["admin.console.access"],
    },
    "support_assistant_enabled": {
        "view": ["platform.support.access"],
        "manage": ["platform.impersonation.start"],
    },
    "admin_console_enabled": {
        "view": ["admin.console.access", "tenant.members.manage", "platform.tenants.manage"],
        "manage": ["admin.console.manage_settings", "tenant.settings.manage", "tenant.members.manage",
                    "tenant.placement.manage", "platform.tenants.manage"],
    },
    "platform_operations": {
        "view": ["platform.tenants.manage", "platform.users.invite", "platform.packages.manage",
                 "platform.entitlements.manage", "platform.support.access", "platform.email.send"],
        "manage": ["platform.tenants.manage", "platform.users.invite", "platform.packages.manage",
                   "platform.entitlements.manage", "platform.smtp.configure", "platform.storage.backup"],
    },
    "i18n": {"view": ["access:dashboard"], "manage": []},
}


def module_access_level(perms, module_key):
    rules = MODULE_PERM_RULES.get(module_key, {"view": [], "manage": []})
    can_view = any(p in perms for p in rules["view"]) or rules["view"] == []
    can_manage = any(p in perms for p in rules["manage"])
    if can_manage:
        return "Full"
    if can_view:
        return "Read"
    return "None"


def item_module_key(item, group_id):
    """Map a sidebar item to a feature-catalog (or synthetic) module key."""
    path = item.get("path", "")
    flag = item.get("flag")

    # Synthetic platform operations / support
    if group_id == "platform-operations":
        return "platform_operations"
    if group_id == "platform-support":
        return "support_assistant_enabled"
    if group_id == "home":
        return "dashboard"

    # Special admin paths that map to tenant-facing modules
    if "/admin/alumni-giving" in path or "/alumni-giving" in path:
        return "alumni_giving_enabled"
    if "/admin/events/moderation" in path:
        return "events_enabled"
    if "/admin/news" in path:
        return "news_enabled"
    if "/admin/groups" in path:
        return "groups_enabled"

    # Communities group has multiple modules
    if group_id == "communities":
        if path.startswith("/events"):
            return "events_enabled"
        if path.startswith("/groups"):
            return "groups_enabled"
        if path.startswith("/alumni-giving"):
            return "alumni_giving_enabled"

    if group_id == "opportunities":
        return "jobs_enabled"
    if group_id == "placement":
        if "outcome" in path or "outcomes" in path:
            return "outcome_evidence_center_enabled"
        return "placements_enabled"
    if group_id == "mentorship":
        return "mentorship_enabled"
    if group_id == "directory":
        return "directory_enabled"
    if group_id == "employer-company":
        return "companies_enabled"

    # Default: use the flag if it is a known module, otherwise admin console
    if flag and flag in MODULE_LABELS:
        return flag
    if flag == "job_alerts_enabled":
        return "jobs_enabled"
    if flag == "content_reports_enabled":
        return "admin_console_enabled"
    if group_id and group_id.startswith("admin-"):
        return "admin_console_enabled"
    return flag


def load_feature_catalog():
    path = os.path.join(REPO, "apps", "reports", "b2f-traceability-2026-07-29-feature-catalog.json")
    with open(path) as f:
        data = json.load(f)
    features = {d["feature_key"]: d for d in data}
    return features


def role_visible_modules(role, perms, nav_groups):
    """Return visible nav items grouped by module key."""
    ctx = build_context(role, perms)
    visible = filter_nav_groups(nav_groups, ctx)
    modules = defaultdict(list)
    for g in visible:
        for it in g["items"]:
            mod = item_module_key(it, g["id"])
            if mod:
                modules[mod].append({
                    "group": g["label"],
                    "group_id": g["id"],
                    "label": it.get("label"),
                    "path": it.get("path"),
                    "permission": it.get("permission"),
                    "flag": it.get("flag"),
                })
    return modules


def add_non_nav_modules(role, perms, module_items, features):
    """Inject modules that are not represented by main sidebar groups."""
    # Messaging
    if has_permission(perms, "messaging.send") and "messaging_enabled" not in module_items:
        module_items["messaging_enabled"] = [{"group": "Header", "group_id": "header", "label": "Messages", "path": "/messages", "permission": "message:users", "flag": "messaging_enabled"}]
    # News
    if has_permission(perms, "news.access") and "news_enabled" not in module_items:
        module_items["news_enabled"] = [{"group": "News Feed", "group_id": "news", "label": "News", "path": "/news", "permission": "access:news", "flag": "news_enabled"}]
    # Notifications (all tenant users with profile settings; explicit permission also grants)
    if ("notifications.access" in perms or (role in TENANT_ROLES and "profile.settings.access" in perms)) and "notifications_enabled" not in module_items:
        module_items["notifications_enabled"] = [{"group": "Header", "group_id": "header", "label": "Notifications", "path": "/notifications", "permission": "access:profile_settings", "flag": "notifications_enabled"}]
    # Profile
    if has_permission(perms, "profile.settings.access") and "profile_enabled" not in module_items:
        module_items["profile_enabled"] = [{"group": "Header", "group_id": "header", "label": "Profile", "path": "/profile", "permission": "access:profile_settings", "flag": "profile_enabled"}]
    # Privacy Center
    if has_permission(perms, "profile.settings.access") and "privacy_center_enabled" not in module_items:
        module_items["privacy_center_enabled"] = [{"group": "Footer / Settings", "group_id": "footer", "label": "Privacy Center", "path": "/privacy-center", "permission": "access:profile_settings", "flag": "privacy_center_enabled"}]
    # Companies (employer profile and CRM)
    if ("company.profile.manage" in perms or "company.crm.manage" in perms) and "companies_enabled" not in module_items:
        perm = "company.crm.manage" in perms and "manage:company_crm" or "manage:company_profile"
        module_items["companies_enabled"] = [{"group": "Companies", "group_id": "companies", "label": "Company", "path": "/company", "permission": perm, "flag": "companies_enabled"}]
    # Mentorship (tenant students/alumni/admins only; employer-hidden)
    if (role in TENANT_ROLES and role != "employer" and
            ("mentorship.request" in perms or "mentorship.manage" in perms)) and "mentorship_enabled" not in module_items:
        perm = "mentorship.request" in perms and "request:mentorship" or "mentorship.manage"
        module_items["mentorship_enabled"] = [{"group": "Mentorship", "group_id": "mentorship", "label": "Mentorship", "path": "/mentorship", "permission": perm, "flag": "mentorship_enabled"}]
    # Alumni Giving — public Contributions for alumni; admin reports come from admin-content nav
    if ((role == "alumni" or "alumni_giving.access" in perms) and
            "alumni_giving_enabled" not in module_items):
        module_items["alumni_giving_enabled"] = [{"group": "Communities", "group_id": "communities", "label": "Contributions", "path": "/alumni-giving", "permission": "access:profile_settings", "flag": "alumni_giving_enabled"}]
    # i18n (all roles if enabled, no permission gate)
    if "i18n" not in module_items:
        module_items["i18n"] = [{"group": "UI", "group_id": "ui", "label": "Language switcher", "path": None, "permission": None, "flag": None}]


def build_matrix():
    role_to_perms = build_role_permissions()
    nav_groups = parse_sidebar()
    features = load_feature_catalog()

    matrix = {
        "generated_at": datetime.utcnow().isoformat() + "Z",
        "source_note": "Built from canonical seed/migrations, sidebarNav.js, capabilityAdapter.js, and the b2f-traceability feature catalog. Assumes all feature flags and complete_campus plan (no tier gating).",
        "caveats": [],
        "roles": [],
    }

    for role in ALL_ROLES:
        perms = role_to_perms.get(role, [])
        modules = role_visible_modules(role, perms, nav_groups)
        add_non_nav_modules(role, perms, modules, features)

        role_obj = {
            "role": role,
            "display_label": ROLE_LABELS[role],
            "abbreviation": ROLE_ABBREVIATIONS[role],
            "home_path": HOME_PATHS.get(role, "/"),
            "permissions": perms,
            "modules": [],
            "cross_functional": compute_cross_functional(role, perms),
        }

        for mod_key in MODULE_ORDER:
            if mod_key not in modules:
                continue
            mod_label = MODULE_LABELS.get(mod_key, mod_key)
            level = module_access_level(perms, mod_key)
            fc = features.get(mod_key, {})
            mod_obj = {
                "module_key": mod_key,
                "module_label": mod_label,
                "access_level": level,
                "sub_modules": modules[mod_key],
                "feature_catalog": fc,
            }
            role_obj["modules"].append(mod_obj)

        matrix["roles"].append(role_obj)

    return matrix


def compute_cross_functional(role, perms):
    return {
        "admin_console_access": can_access_admin_console(perms),
        "super_admin_actions": can_perform_super_admin(perms),
        "platform_level_user": is_platform_level(perms),
        "platform_support_user": is_platform_support(perms),
        "manage_placement": can_manage_placement(perms),
        "manage_tenants": can_manage_tenants(perms),
        "manage_tenant_members": can_manage_tenant_members(perms),
        "invite_platform_users": can_invite_platform_users(perms),
        "view_as_impersonation": can_start_view_as(perms),
        "data_upload": can_upload_data(perms),
        "data_download": can_download_data(perms),
        "data_export": can_export_data(perms),
        "data_import": can_import_data(perms),
    }


def render_json(matrix):
    path = os.path.join(OUT_DIR, "role_feature_matrix.json")
    with open(path, "w") as f:
        json.dump(matrix, f, indent=2)


def render_csv(matrix):
    path = os.path.join(OUT_DIR, "role_feature_matrix.csv")
    with open(path, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["role", "display_label", "module", "access_level", "sub_module", "sub_module_path", "permission"])
        for r in matrix["roles"]:
            for mod in r["modules"]:
                for sub in mod["sub_modules"]:
                    writer.writerow([
                        r["role"], r["display_label"], mod["module_label"],
                        mod["access_level"], sub["label"], sub.get("path"), sub.get("permission"),
                    ])


def render_readme(matrix):
    path = os.path.join(OUT_DIR, "01_README.md")
    with open(path, "w") as f:
        f.write("# ForgeCircle Role x Module / Feature Matrix\n\n")
        f.write(f"**Generated:** {matrix['generated_at']}\n\n")
        f.write("## Scope\n\n")
        f.write("This matrix maps the 13 canonical ForgeCircle roles to the product modules, ")
        f.write("sub-modules (sidebar items), and feature-catalog sub-features (routes, RPCs, tables).\n\n")
        f.write("## Sources\n\n")
        f.write("- `supabase/seed.sql` (permission + role catalog)\n")
        f.write("- `supabase/migrations/20260731_100000_v1_add_missing_platform_roles.sql`\n")
        f.write("- `supabase/migrations_legacy_archived/20260802_000001_v1_add_platform_support_role.sql`\n")
        f.write("- `supabase/migrations/20260730_413600_v1_platform_settings_permission.sql`\n")
        f.write("- `apps/web/src/navigation/sidebarNav.js`\n")
        f.write("- `apps/web/src/utils/capabilityAdapter.js` and `legacyPermissionAdapter.js`\n")
        f.write("- `apps/reports/b2f-traceability-2026-07-29-feature-catalog.json`\n\n")
        f.write("## Assumptions\n\n")
        f.write("- All feature flags are enabled (tenant package = `complete_campus`).\n")
        f.write("- Tier gating is disabled (`TIER_GATES = {}`).\n")
        f.write("- Users hold a single active role (no cross-layer tenant+platform membership).\n")
        f.write("- The matrix reflects the **committed canonical source**, not a live database.\n\n")
        f.write("## Files\n\n")
        f.write("- `02_role_module_summary.md` — compact role x module access-level table.\n")
        f.write("- `03_role_detailed_breakdown.md` — per-role module and sub-module list.\n")
        f.write("- `04_cross_functional_matrix.md` — cross-functional capabilities per role.\n")
        f.write("- `role_feature_matrix.json` — machine-readable full matrix.\n")
        f.write("- `role_feature_matrix.csv` — flattened role/module/sub-module rows.\n\n")
        f.write("## Access Level Legend\n\n")
        f.write("- **Full** — create / manage / admin access.\n")
        f.write("- **Read** — view / list / consume access.\n")
        f.write("- **Partial** — some sub-features only.\n")
        f.write("- **None** — not visible/accessible.\n\n")
        f.write("## Known Canonical Source Gaps\n\n")
        for c in detect_caveats(matrix):
            f.write(f"- {c}\n")
        f.write("\n")


def detect_caveats(matrix):
    caveats = []
    for r in matrix["roles"]:
        perms = r["permissions"]
        role = r["role"]
        if role == "placement_officer" and "jobs.manage" not in perms:
            caveats.append("placement_officer seed lacks `jobs.manage` (test expectation).")
        if role == "institute_owner" and "placement_drives.manage" not in perms:
            caveats.append("institute_owner seed lacks `placement_drives.manage`; placement module sidebar may be empty.")
        if role in {"admin", "tenant_admin", "institute_owner"} and "mentorship.request" not in perms:
            caveats.append(f"{role} seed lacks `mentorship.request`; mentorship nav may be hidden.")
        if role in {"student", "alumni", "employer", "institute_owner"} and "notifications.access" not in perms:
            caveats.append(f"{role} seed lacks `notifications.access`; notifications nav may be hidden.")
        if role in PLATFORM_ROLES and "profile.settings.access" not in perms:
            caveats.append(f"{role} platform role lacks `profile.settings.access`; profile/privacy routes may be hidden.")
        if any(p in perms for p in DATA_UPLOAD_PERMISSIONS + DATA_DOWNLOAD_PERMISSIONS + DATA_EXPORT_PERMISSIONS + DATA_IMPORT_PERMISSIONS):
            pass
    if not any(has_permission(r["permissions"], "data.upload") for r in matrix["roles"]):
        caveats.append("No canonical role is currently granted `data.*` upload/download/export/import permissions.")
    return list(dict.fromkeys(caveats))


def render_summary_table(matrix):
    path = os.path.join(OUT_DIR, "02_role_module_summary.md")
    # Build a map of role -> module -> level
    access = {}
    for r in matrix["roles"]:
        access[r["role"]] = {m["module_key"]: m["access_level"] for m in r["modules"]}

    with open(path, "w") as f:
        f.write("# Role x Module Summary\n\n")
        f.write("Rows = modules (product areas). Columns = canonical roles.\n\n")
        f.write("| Module | " + " | ".join(ROLE_ABBREVIATIONS[r] for r in ALL_ROLES) + " |\n")
        f.write("|--------|" + "|".join("---" for _ in ALL_ROLES) + "|\n")
        for mod in MODULE_ORDER:
            if mod == "i18n":
                continue
            label = MODULE_LABELS[mod]
            cells = []
            for role in ALL_ROLES:
                lvl = access.get(role, {}).get(mod, "None")
                cells.append(lvl)
            f.write(f"| {label} | " + " | ".join(cells) + " |\n")

        f.write("\n### Access Level Abbreviations\n\n")
        f.write("- **Full** = create/manage/admin\n")
        f.write("- **Read** = view/list/consume\n")
        f.write("- **Partial** = some sub-features only\n")
        f.write("- **None** = not visible/accessible\n\n")


def render_detailed(matrix):
    path = os.path.join(OUT_DIR, "03_role_detailed_breakdown.md")
    with open(path, "w") as f:
        f.write("# Per-Role Detailed Breakdown\n\n")
        for r in matrix["roles"]:
            f.write(f"## {r['display_label']} (`{r['role']}`)\n\n")
            f.write(f"- **Home path:** {r['home_path']}\n")
            f.write(f"- **Layer:** {'Platform' if r['role'] in PLATFORM_ROLES else 'Tenant'}\n")
            f.write(f"- **Access level:** {r['cross_functional']['admin_console_access'] and 'Admin console' or '-'}; ")
            f.write(f"{r['cross_functional']['platform_level_user'] and 'Platform level' or '-'}; ")
            f.write(f"{r['cross_functional']['platform_support_user'] and 'Support' or '-'}\n\n")
            f.write("### Canonical Permissions\n\n")
            f.write(", ".join(f"`{p}`" for p in r["permissions"][:20]))
            if len(r["permissions"]) > 20:
                f.write(f" (+ {len(r['permissions'])-20} more)")
            f.write("\n\n")
            f.write("### Modules & Sub-Modules\n\n")
            if not r["modules"]:
                f.write("_No modules visible with the source permissions._\n\n")
                continue
            for mod in r["modules"]:
                f.write(f"#### {mod['module_label']} — {mod['access_level']}\n\n")
                for sub in mod["sub_modules"]:
                    p = sub.get("path") or ""
                    f.write(f"- **{sub['label']}**" + (f" (`{p}`)" if p else "") + "\n")
                if mod.get("feature_catalog"):
                    fc = mod["feature_catalog"]
                    f.write("\n**Feature catalog sub-features:**\n\n")
                    routes = fc.get("routes", [])
                    if routes:
                        f.write("- Routes: " + ", ".join(f"`{x}`" for x in routes[:8]))
                        if len(routes) > 8:
                            f.write(f" (+{len(routes)-8})")
                        f.write("\n")
                    rpcs = fc.get("backend_bindings", {}).get("rpcs", [])
                    if rpcs:
                        f.write("- RPCs: " + ", ".join(f"`{x}`" for x in rpcs[:6]))
                        if len(rpcs) > 6:
                            f.write(f" (+{len(rpcs)-6})")
                        f.write("\n")
                    tables = fc.get("backend_bindings", {}).get("tables", [])
                    if tables:
                        f.write("- Tables: " + ", ".join(f"`{x}`" for x in tables[:6]))
                        if len(tables) > 6:
                            f.write(f" (+{len(tables)-6})")
                        f.write("\n")
                f.write("\n")


def render_cross_functional(matrix):
    path = os.path.join(OUT_DIR, "04_cross_functional_matrix.md")
    with open(path, "w") as f:
        f.write("# Cross-Functional Capability Matrix\n\n")
        f.write("| Capability | " + " | ".join(ROLE_ABBREVIATIONS[r] for r in ALL_ROLES) + " |\n")
        f.write("|------------|" + "|".join("---" for _ in ALL_ROLES) + "|\n")

        caps = [
            ("Admin Console", "admin_console_access"),
            ("Super-Admin Actions", "super_admin_actions"),
            ("Platform Level", "platform_level_user"),
            ("Platform Support Queue", "platform_support_user"),
            ("Manage Placement", "manage_placement"),
            ("Manage Tenants", "manage_tenants"),
            ("Manage Tenant Members", "manage_tenant_members"),
            ("Invite Platform Users", "invite_platform_users"),
            ("View-As / Impersonation", "view_as_impersonation"),
            ("Data Upload", "data_upload"),
            ("Data Download", "data_download"),
            ("Data Export", "data_export"),
            ("Data Import", "data_import"),
        ]
        for label, key in caps:
            row = [label]
            for r in matrix["roles"]:
                val = r["cross_functional"].get(key)
                row.append("Yes" if val else "No")
            f.write("| " + " | ".join(row) + " |\n")


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    matrix = build_matrix()
    render_json(matrix)
    render_csv(matrix)
    render_readme(matrix)
    render_summary_table(matrix)
    render_detailed(matrix)
    render_cross_functional(matrix)
    print("Generated matrix files in", OUT_DIR)


if __name__ == "__main__":
    main()
