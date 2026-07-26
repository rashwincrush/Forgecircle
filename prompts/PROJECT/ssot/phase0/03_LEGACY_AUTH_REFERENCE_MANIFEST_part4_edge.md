# Legacy Auth Manifest — Edge Functions

Total matches: 8

## Summary by Pattern

| Pattern | Count |
|---------|------:|
| profiles.role or profile.role | 3 |
| placement_officer literal | 2 |
| super_admin literal | 2 |
| is_admin (JS/SQL) | 1 |

## Matches

| File | Line | Pattern | Module | Wave | Intended Replacement | Snippet |
|------|------|---------|--------|------|----------------------|---------|
| supabase/functions/admin-invite-user/index.ts | 42 | placement_officer literal | edge-function | 2 | tenant_memberships.tenant_role + permission check | `"placement_officer",` |
| supabase/functions/admin-invite-user/index.ts | 43 | super_admin literal | edge-function | 2 | adjudicate to platform_role or tenant_role per role mapping matrix | `"super_admin",` |
| supabase/functions/admin-invite-user/index.ts | 56 | placement_officer literal | edge-function | 2 | tenant_memberships.tenant_role + permission check | `"placement_officer": "placement_officer",` |
| supabase/functions/admin-invite-user/index.ts | 57 | super_admin literal | edge-function | 2 | adjudicate to platform_role or tenant_role per role mapping matrix | `"super_admin": "tenant_admin",` |
| supabase/functions/admin-invite-user/index.ts | 198 | profiles.role or profile.role | edge-function | 2 | canonical get_app_context / platform_memberships.platform_role / tenant_memberships.tenant_role | `// CIRCLE-282: Insert profiles row (no profiles.role — tenant_role is the SSOT)` |
| supabase/functions/import-processor/validators.ts | 106 | is_admin (JS/SQL) | edge-function | 2 | canonical has_platform_permission / has_tenant_permission | `is_admin: '',` |
| supabase/functions/admin-narrative/index.ts | 145 | profiles.role or profile.role | edge-function | 2 | canonical get_app_context / platform_memberships.platform_role / tenant_memberships.tenant_role | `// FC-SEC-P2: count canonical tenant memberships by role, not profiles.role` |
| supabase/functions/_shared/canonicalAuth.ts | 2 | profiles.role or profile.role | edge-function | 2 | canonical get_app_context / platform_memberships.platform_role / tenant_memberships.tenant_role | `// Replaces direct reads of profiles.role / profiles.is_admin with the` |