#!/usr/bin/env python3
"""Generate per-role, per-module demo walkthroughs based on the Live UI/UX Playbook.

Reads `role_feature_matrix.json` and emits one markdown file per module per role,
plus a role intro and a master index. This follows the playbook phases and the
Large Task Splitting Rule (each .md is one module, not a giant all-in-one file).
"""
import json
import os
import re
from datetime import datetime

REPO = os.getcwd()
BASE_DIR = os.path.join(REPO, "apps", "reports", "role_feature_matrix_2026-07-31", "demo-walkthroughs")
MATRIX_PATH = os.path.join(REPO, "apps", "reports", "role_feature_matrix_2026-07-31", "role_feature_matrix.json")
README_PATH = os.path.join(REPO, "apps", "reports", "role_feature_matrix_2026-07-31", "01_README.md")


def load_matrix():
    with open(MATRIX_PATH) as f:
        return json.load(f)


def load_caveats():
    if not os.path.exists(README_PATH):
        return []
    with open(README_PATH) as f:
        text = f.read()
    m = re.search(r"## Known Canonical Source Gaps\n\n(.+?)(?:\n##|\Z)", text, re.DOTALL)
    if not m:
        return []
    return [line.lstrip("- ").strip() for line in m.group(1).strip().splitlines() if line.startswith("-")]


def role_caveats(role, caveats):
    # Match the role as a whole word, not as a substring of another role like "platform_admin"
    pattern = re.compile(r"\b" + re.escape(role) + r"\b")
    return [c for c in caveats if pattern.search(c)]


def make_slug(s):
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")


def role_env_var(role):
    mapping = {
        "platform_owner": "V2_PLATFORM_OWNER_EMAIL",
        "platform_admin": "V2_PLATFORM_ADMIN_EMAIL",
        "customer_success_manager": "V2_CSM_EMAIL",
        "account_manager": "V2_AM_EMAIL",
        "implementation_officer": "V2_IO_EMAIL",
        "platform_support": "V2_PLATFORM_SUPPORT_EMAIL",
        "student": "V2_TENANT_A_STUDENT_EMAIL",
        "alumni": "V2_TENANT_A_ALUMNI_EMAIL",
        "employer": "V2_TENANT_A_EMPLOYER_EMAIL",
        "placement_officer": "V2_TENANT_A_PLACEMENT_OFFICER_EMAIL",
        "admin": "V2_TENANT_A_ADMIN_EMAIL",
        "tenant_admin": "V2_TENANT_A_TENANT_ADMIN_EMAIL",
        "institute_owner": "V2_TENANT_A_INSTITUTE_OWNER_EMAIL",
    }
    return mapping.get(role, f"V2_{role.upper()}_EMAIL")


def feature_catalog_excerpt(fc, max_routes=5, max_rpcs=5, max_tables=5):
    parts = []
    routes = fc.get("routes", [])
    if routes:
        parts.append("- Routes: " + ", ".join(f"`{r}`" for r in routes[:max_routes]) +
                     (f" (+{len(routes)-max_routes} more)" if len(routes) > max_routes else ""))
    rpcs = fc.get("backend_bindings", {}).get("rpcs", [])
    if rpcs:
        parts.append("- RPCs: " + ", ".join(f"`{r}`" for r in rpcs[:max_rpcs]) +
                     (f" (+{len(rpcs)-max_rpcs} more)" if len(rpcs) > max_rpcs else ""))
    tables = fc.get("backend_bindings", {}).get("tables", [])
    if tables:
        parts.append("- Tables: " + ", ".join(f"`{t}`" for t in tables[:max_tables]) +
                     (f" (+{len(tables)-max_tables} more)" if len(tables) > max_tables else ""))
    return "\n".join(parts) if parts else "_No feature catalog entry for this module._"


def render_module_file(r, mod, role_dir):
    role = r["role"]
    mod_slug = make_slug(mod["module_label"])
    path = os.path.join(role_dir, f"{mod_slug}.md")

    lines = []
    lines.append(f"# {r['display_label']} — {mod['module_label']}\n")
    lines.append(f"**Role:** `{role}`  ")
    lines.append(f"**Module:** `{mod['module_key']}`  ")
    lines.append(f"**Access level:** `{mod['access_level']}`  ")
    lines.append(f"**Home path:** `{r['home_path']}`\n")

    if mod["sub_modules"]:
        lines.append("## Sub-modules to visit\n")
        for sub in mod["sub_modules"]:
            p = sub.get("path") or "_sidebar / header only_"
            lines.append(f"- **{sub['label']}** — `{p}`")
        lines.append("\n")

    lines.append("## Live demo steps\n")
    if mod["sub_modules"] and mod["sub_modules"][0].get("path"):
        first_path = mod["sub_modules"][0].get("path", "/")
        first_label = mod["sub_modules"][0]["label"]
        lines.append(f"1. Log in as `{r['display_label']}` (`{role}`).")
        lines.append(f"2. Land on the role home: `{r['home_path']}`.")
        if first_path.startswith("/"):
            lines.append(f"3. Navigate to `{first_path}` (via sidebar or direct URL).")
        else:
            lines.append(f"3. Click **{first_label}** in the sidebar.")
        lines.append("4. Hold on the screen for **7 seconds** for the viewer.")
        lines.append("5. If access level is `Full`, exercise the create / edit / manage CTA.")
        lines.append("   If `Read`, scroll the list, use search/filters, and open a single row/detail.")
        lines.append("6. Screenshot and record the final URL.")
        lines.append("7. Return to the role home before the next module.")
    else:
        lines.append("1. Log in as the role.")
        lines.append(f"2. Open the role home (`{r['home_path']}`).")
        lines.append("3. Interact with the primary widget (cards, language switcher, notifications bell).")
        lines.append("4. Hold for 7 seconds, screenshot, and record the URL.")
    lines.append("\n")

    lines.append("## UI/UX inspection checklist\n")
    lines.append("- [ ] **Headings** — clear `h1`/`h2` hierarchy, no duplicate titles")
    lines.append("- [ ] **Sidebar / nav** — only expected modules visible, no empty groups")
    lines.append("- [ ] **Loading** — data appears within 3 seconds, skeleton shown if applicable")
    lines.append("- [ ] **Empty state** — helpful message when no data exists")
    lines.append("- [ ] **CTAs** — primary action visible, enabled, and clearly labeled")
    lines.append("- [ ] **Forms** — inputs have labels/placeholders, validation messages work")
    lines.append("- [ ] **Tables/cards** — data readable, sorting/pagination functional")
    lines.append("- [ ] **Images** — have `alt` text and load without 404")
    lines.append("- [ ] **Scroll / overflow** — no unexpected overflow at 1280×720")
    lines.append("- [ ] **A11y** — focus states, `aria-label`, and roles present")
    lines.append("\n")

    lines.append("## Console-error checkpoints\n")
    lines.append("Watch the browser console and network tab while running this module:")
    lines.append("- [ ] No `console.error` or `console.warn`")
    lines.append("- [ ] No uncaught `pageerror` exceptions")
    lines.append("- [ ] No HTTP 4xx/5xx responses")
    lines.append("- [ ] No `requestfailed` events (CORS, timeout, net error)")
    lines.append("- [ ] No `PGRST202` / `Could not find the function` errors")
    lines.append("- [ ] No React key/re-render warnings")
    lines.append("\n")

    lines.append("## Feature-catalog sub-features\n")
    lines.append(feature_catalog_excerpt(mod.get("feature_catalog", {})))
    lines.append("\n\n")

    lines.append("## If something breaks\n")
    lines.append("1. Screenshot the broken state and copy the console stack trace.")
    lines.append("2. Capture the failing RPC URL + HTTP status.")
    lines.append("3. Use ForgeCircle MCP `execute_sql` to inspect the relevant table(s).")
    lines.append("4. Check `role_permissions` for this role and the required permission.")
    lines.append("5. If a permission is missing, prepare a migration and apply via MCP.")
    lines.append("6. Re-run this module file's steps to verify.")
    lines.append("\n")

    with open(path, "w") as f:
        f.write("\n".join(lines))
    return f"{mod_slug}.md"


def render_role_intro(r, caveats, role_dir):
    role = r["role"]
    env_var = role_env_var(role)
    role_caveat_list = role_caveats(role, caveats)
    path = os.path.join(role_dir, "00_intro.md")

    lines = []
    lines.append(f"# {r['display_label']} — Demo Introduction\n")
    lines.append(f"**Role:** `{role}`  ")
    lines.append(f"**Layer:** {'Platform' if role in ['platform_owner','platform_admin','customer_success_manager','account_manager','implementation_officer','platform_support'] else 'Tenant'}  ")
    lines.append(f"**Home path:** `{r['home_path']}`\n")

    lines.append("## Test account\n")
    lines.append(f"- Email env var: `${env_var}` (from `apps/web/.env.e2e.local`)")
    lines.append("- Password env var: `$CANONICAL_TEST_PASSWORD`")
    lines.append("- Login URL: `/login?test-mode=1`")
    lines.append("\n**Do not print credential values in logs or screenshots.**\n")

    lines.append("## Environment verification (before every demo)\n")
    lines.append("- [ ] Vite dev server running on `:3000`")
    lines.append("- [ ] `apps/web/.env` points to production Supabase")
    lines.append("- [ ] `apps/web/.env.e2e.local` has the role email and `CANONICAL_TEST_PASSWORD`")
    lines.append("- [ ] Playwright + Chromium installed")
    lines.append("- [ ] ForgeCircle MCP enabled for DB investigation")
    lines.append("\nQuick production auth test:")
    lines.append("```bash")
    lines.append("ANON_KEY=$(grep REACT_APP_SUPABASE_ANON_KEY apps/web/.env | cut -d= -f2-)")
    lines.append(f"EMAIL=$(grep {env_var} apps/web/.env.e2e.local | cut -d= -f2-)")
    lines.append("PASSWORD=$(grep CANONICAL_TEST_PASSWORD apps/web/.env.e2e.local | cut -d= -f2-)")
    lines.append('curl -s "https://sjksibkuxvduuuvakwqx.supabase.co/auth/v1/token?grant_type=password" \\')
    lines.append('  -X POST -H "apikey: $ANON_KEY" -H "Content-Type: application/json" \\')
    lines.append('  -d "{\\"email\\":\\"$EMAIL\\",\\"password\\":\\"$PASSWORD\\"}" | python3 -c "import json,sys; d=json.load(sys.stdin); print(\'LOGIN OK\' if \'access_token\' in d else f\'FAIL: {d}\')"')
    lines.append("```\n")

    lines.append("## Cross-functional capabilities to spot-check\n")
    cf = r["cross_functional"]
    for label, key in [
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
    ]:
        lines.append(f"- {'[x]' if cf.get(key) else '[ ]'} {label}")
    lines.append("\n")

    if role_caveat_list:
        lines.append("## Known canonical source gaps for this role\n")
        for c in role_caveat_list:
            lines.append(f"- {c}")
        lines.append("\n")

    lines.append("## Module files for this role\n")
    for mod in r["modules"]:
        mod_slug = make_slug(mod["module_label"])
        lines.append(f"- [{mod['module_label']} ({mod['access_level']})]({mod_slug}.md)")
    lines.append("\n")

    lines.append("## Logout\n")
    lines.append("1. Click the user avatar / logout button.")
    lines.append("2. Confirm redirect to `/login?test-mode=1`.")
    lines.append("3. Clear `localStorage`/`sessionStorage` if using `test-mode=1`.")
    lines.append("4. No console errors on logout.\n")

    with open(path, "w") as f:
        f.write("\n".join(lines))


def render_master_index(matrix, caveats):
    lines = []
    lines.append("# Role-by-Role, Module-by-Module Demo Walkthroughs\n")
    lines.append("Generated from the role-feature matrix and the **Live Production UI/UX Inspection & Error Fix Playbook**.\n")
    lines.append("Each role has its own folder. Inside each folder you will find:")
    lines.append("- `00_intro.md` — role setup, environment checks, cross-functional capabilities, known gaps, logout")
    lines.append("- `<module>.md` — one module at a time: sub-modules, demo steps, UI/UX inspection, console-error checkpoints, and feature-catalog sub-features\n")
    lines.append("## Roles\n")
    for r in matrix["roles"]:
        role_dir = make_slug(r["role"])
        lines.append(f"- **{r['display_label']}** (`{r['role']}`) — [`{role_dir}/00_intro.md`]({role_dir}/00_intro.md)")
    lines.append("\n## Running a demo\n")
    lines.append("1. `pnpm dev:web` (or ensure Vite is on `:3000`)")
    lines.append("2. For an automated run:")
    lines.append("   ```bash")
    lines.append("   cd apps/web")
    lines.append("   npx playwright test --config=playwright.demo.config.ts tests/e2e/demo/<role>-live-demo.spec.ts")
    lines.append("   ```")
    lines.append("3. For a manual run, follow the per-module `.md` files in order.")
    lines.append("\n## Global canonical source gaps\n")
    for c in caveats:
        lines.append(f"- {c}")
    return "\n".join(lines)


def main():
    matrix = load_matrix()
    caveats = load_caveats()
    os.makedirs(BASE_DIR, exist_ok=True)

    for r in matrix["roles"]:
        role_dir = os.path.join(BASE_DIR, make_slug(r["role"]))
        os.makedirs(role_dir, exist_ok=True)
        render_role_intro(r, caveats, role_dir)
        for mod in r["modules"]:
            render_module_file(r, mod, role_dir)

    index = render_master_index(matrix, caveats)
    with open(os.path.join(BASE_DIR, "00_index.md"), "w") as f:
        f.write(index)

    print(f"Generated per-module walkthroughs under {BASE_DIR}")


if __name__ == "__main__":
    main()
