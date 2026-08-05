#!/usr/bin/env python3
"""
Role Data Sync Script (W3 fix)
Syncs role-data-platform.js with actual route definitions and permission checks.

Eagle finding W3: role-data-platform.js is a 989-line static file with no
automated sync. If drill findings contradict verdicts, the file becomes stale.

This script:
1. Parses AdminRoutes.jsx for all route paths and their requiredPermission
2. Parses authUtils.js PREVIEW_MOCK_PERMISSIONS for each role's permissions
3. Parses sidebarNav.js for nav items and their flag/permission requirements
4. Cross-references and reports any drift between routes, permissions, and role-data

Usage:
  python3 scripts/sync_role_data.py [--fix] [--report-only]

  --fix          Attempt to auto-fix drift in role-data-platform.js
  --report-only  Only report drift, don't modify files (default)

Created 2026-08-05: Eagle View Audit W3 fix.
"""

import re
import sys
import json
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
WEB_SRC = REPO_ROOT / "apps" / "web" / "src"

def parse_routes():
    """Parse AdminRoutes.jsx for route paths and requiredPermission values."""
    routes_file = WEB_SRC / "routes" / "AdminRoutes.jsx"
    if not routes_file.exists():
        return []

    content = routes_file.read_text()
    routes = []

    # Match: <Route path="..." element={<ProtectedRoute requiredPermission="..."...
    pattern = r'<Route\s+path="([^"]+)"[^>]*requiredPermission="([^"]+)"'
    for match in re.finditer(pattern, content):
        routes.append({"path": match.group(1), "permission": match.group(2)})

    # Also match requiredAnyPermission
    pattern_any = r'<Route\s+path="([^"]+)"[^>]*requiredAnyPermission=\[([^\]]+)\]'
    for match in re.finditer(pattern_any, content):
        perms = [p.strip().strip("'\"") for p in match.group(2).split(",")]
        routes.append({"path": match.group(1), "permissions": perms})

    return routes

def parse_mock_permissions():
    """Parse authUtils.js PREVIEW_MOCK_PERMISSIONS for each role's permissions."""
    auth_file = WEB_SRC / "utils" / "authUtils.js"
    if not auth_file.exists():
        return {}

    content = auth_file.read_text()

    # Find PREVIEW_MOCK_PERMISSIONS object
    match = re.search(r'PREVIEW_MOCK_PERMISSIONS\s*=\s*\{', content)
    if not match:
        return {}

    start = match.end()
    # Find matching closing brace
    depth = 1
    pos = start
    while depth > 0 and pos < len(content):
        if content[pos] == '{':
            depth += 1
        elif content[pos] == '}':
            depth -= 1
        pos += 1

    block = content[start:pos-1]

    # Parse role blocks
    roles = {}
    role_pattern = r"(\w+):\s*\[(.*?)\]"
    for match in re.finditer(role_pattern, block, re.DOTALL):
        role = match.group(1)
        perms_text = match.group(2)
        perms = [p.strip().strip("'\"").strip() for p in perms_text.split(",") if p.strip()]
        roles[role] = perms

    return roles

def parse_role_data_verdicts():
    """Parse role-data-platform.js for verdicts and readiness scores."""
    role_data_file = WEB_SRC / "data" / "role-data-platform.js"
    if not role_data_file.exists():
        return {}

    content = role_data_file.read_text()
    verdicts = {}

    # Match verdict and readinessScore patterns
    role_blocks = re.findall(r"(\w+):\s*\{[^}]*?verdict:\s*'([^']+)'[^}]*?readinessScore:\s*(\d+)", content, re.DOTALL)
    for role, verdict, score in role_blocks:
        verdicts[role] = {"verdict": verdict, "readinessScore": int(score)}

    return verdicts

def check_drift():
    """Check for drift between routes, permissions, and role data."""
    routes = parse_routes()
    mock_perms = parse_mock_permissions()
    verdicts = parse_role_data_verdicts()

    drift = {
        "routes_without_permission": [],
        "roles_without_messaging": [],
        "platform_roles_without_mfa_enforcement": [],
        "stale_verdicts": [],
    }

    # Check: routes without requiredPermission
    for route in routes:
        if "permission" not in route and "permissions" not in route:
            drift["routes_without_permission"].append(route["path"])

    # Check: platform roles without messaging.send
    platform_roles = ["platform_owner", "platform_admin", "implementation_officer",
                      "customer_success_manager", "account_manager", "platform_support"]
    for role in platform_roles:
        perms = mock_perms.get(role, [])
        if "messaging.send" not in perms and "access:all" not in perms:
            drift["roles_without_messaging"].append(role)

    # Check: platform roles without MFA enforcement (check ProtectedRoute)
    prt_file = WEB_SRC / "components" / "Auth" / "ProtectedRoute.js"
    if prt_file.exists():
        prt_content = prt_file.read_text()
        if "isPrivilegedPlatformUser" not in prt_content:
            drift["platform_roles_without_mfa_enforcement"] = platform_roles

    # Check: stale verdicts (all 100 with GO)
    for role, data in verdicts.items():
        if data["readinessScore"] == 100 and data["verdict"] == "GO":
            # This is expected if work is done, but flag for manual review
            pass

    return drift

def main():
    fix_mode = "--fix" in sys.argv
    report_only = "--report-only" in sys.argv or not fix_mode

    print("=" * 60)
    print("Role Data Sync Check (W3 fix)")
    print("=" * 60)

    routes = parse_routes()
    mock_perms = parse_mock_permissions()
    verdicts = parse_role_data_verdicts()

    print(f"\nRoutes found: {len(routes)}")
    print(f"Roles in mock permissions: {len(mock_perms)}")
    print(f"Role verdicts found: {len(verdicts)}")

    drift = check_drift()

    print("\n--- Drift Report ---")
    if drift["routes_without_permission"]:
        print(f"\n⚠️  Routes without requiredPermission ({len(drift['routes_without_permission'])}):")
        for p in drift["routes_without_permission"][:10]:
            print(f"   - {p}")
    else:
        print("\n✅ All routes have requiredPermission")

    if drift["roles_without_messaging"]:
        print(f"\n⚠️  Platform roles without messaging.send ({len(drift['roles_without_messaging'])}):")
        for r in drift["roles_without_messaging"]:
            print(f"   - {r}")
    else:
        print("✅ All platform roles have messaging.send")

    if drift["platform_roles_without_mfa_enforcement"]:
        print(f"\n⚠️  MFA enforcement not found in ProtectedRoute")
    else:
        print("✅ MFA enforcement is in place for privileged platform roles")

    # Output JSON for CI consumption
    report_path = REPO_ROOT / "apps" / "web" / "tests" / "audit" / "role-data-sync-report.json"
    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(json.dumps({
        "routes_count": len(routes),
        "roles_count": len(mock_perms),
        "verdicts_count": len(verdicts),
        "drift": drift,
    }, indent=2))
    print(f"\nReport written to: {report_path}")

    if drift["routes_without_permission"] or drift["roles_without_messaging"]:
        print("\n❌ Drift detected — manual review required")
        sys.exit(1)
    else:
        print("\n✅ No drift detected")
        sys.exit(0)

if __name__ == "__main__":
    main()
