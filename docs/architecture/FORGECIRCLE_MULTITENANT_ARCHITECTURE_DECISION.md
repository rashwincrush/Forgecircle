# ForgeCircle Multi-Tenant Architecture Decision

**Status:** Draft for founder approval  
**Mode:** Discovery and design only; no database or application changes authorized  
**Date:** 2026-07-18  
**Project:** `PROJ-FORGECIRCLE`

## 1. Decision summary

ForgeCircle will use a shared SaaS platform with one tenant per college or institution.

- Departments, campuses, faculties, and alumni chapters are organizational scopes inside a tenant, not separate tenants by default.
- Platform roles and tenant roles are separate authorization domains.
- Tenant modules are configurable per tenant, independently of future pricing decisions.
- Alumni or student population is not an access cap in the architecture.
- Tenant administration is delegated to multiple functional administrators.
- Tenant retirement and irreversible deletion require Platform Owner approval.
- Platform support access is temporary, explicit, and audited.
- The current single-tenant data model must be migrated before `multi_tenant_enabled` is activated.

Pricing is intentionally not decided by this document. The entitlement model must support flat packages, module packages, add-ons, usage measurements, and future hybrid pricing without changing tenant isolation.

## 2. Current-state evidence

The repository already contains a partial control plane:

- `tenants`
- `tenant_memberships`
- `tenant_entitlements`
- `tenant_feature_flags`
- `tenant_customizations`
- `feature_catalog`
- `feature_dependencies`
- `packages`
- `package_features`
- `admin_impersonation_sessions`

The current repository evidence also shows:

- `tenant_memberships.role` is a text field.
- The global `app_role_enum` currently contains `alumni`, `employer`, `admin`, `super_admin`, `student`, and `mentor`.
- `admin_actions` exists but does not currently contain `tenant_id` or `scope_type`.
- `get_activity_logs()` checks global `admin`/`super_admin` roles and is not yet a tenant-scoped owner/activity contract.
- Only a small subset of business tables currently has `tenant_id`; most business data remains user-scoped or global.
- `multi_tenant_enabled` is currently disabled.

Therefore, this is an architecture migration, not an eight-enum-value or one-function change.

## 3. Authorization domains

### 3.1 Platform roles

Platform roles belong to ForgeCircle employees and operate globally:

| Role | Authority |
|---|---|
| `platform_owner` | Founder-level authority; approves retirement, deletion, ownership transfer, platform admins, and break-glass access |
| `platform_admin` | Creates tenants, manages platform operations, assigns implementation staff, and handles normal tenant operations |
| `implementation_admin` | Configures discovery blueprints, fields, templates, branding preparation, imports, and UAT for assigned tenants |
| `support_admin` | Performs diagnostics and approved support sessions; no unrestricted default tenant-content access |

Platform roles should be stored in a dedicated `platform_memberships` table or equivalent platform authorization model, not mixed into tenant membership roles. Existing `profiles.role` values should be retained temporarily only for backward compatibility during migration.

### 3.2 Tenant roles

Tenant roles belong to college members and are assigned through `tenant_memberships`:

| Role | Scope |
|---|---|
| `tenant_owner` | Full authority inside one tenant; manages tenant team and institutional settings |
| `tenant_admin` | General tenant operations, excluding owner-only controls |
| `placement_admin` | Placement drives, companies, eligibility, interviews, offers, and placement reporting |
| `alumni_admin` | Alumni directory, giving, mentorship approvals, and alumni engagement |
| `communications_admin` | News, events, groups, communications, and email templates |
| `user_admin` | Invitations, imports, profile approvals, and user lifecycle operations |
| `content_moderator` | Content reports, groups, comments, and event moderation |
| `report_viewer` | Read-only institutional reports |

Multiple people may hold the same role. The system should not hard-code an alumni-count-based limit. Future seat limits, if desired, belong to billing or entitlement configuration.

The tenant owner should not be called `super_admin` in the new model. Existing `admin` and `super_admin` values require a compatibility migration and must not remain ambiguous indefinitely.

## 4. Permission model

Permissions are the enforcement primitive; roles are named bundles of permissions.

Proposed control-plane tables:

- `permission_catalog`
- `role_catalog`
- `role_permissions`
- `platform_memberships`
- `tenant_memberships`
- `organizational_units`
- `membership_unit_scopes`

Example permission keys:

```text
tenants:create
tenants:retire:request
tenants:retire:approve
tenants:delete:approve
tenant:config:manage
tenant:branding:manage
tenant:modules:manage
tenant:admins:manage
users:invite
users:import
users:approve
users:block
placement:manage
placement:reports:view
alumni:manage
giving:manage
communications:manage
content:moderate
audit:tenant:view
support:session:request
support:session:approve
support:break_glass:approve
```

Rules:

1. Tenant roles cannot grant platform permissions.
2. Platform administrators cannot grant themselves `tenants:retire:approve` or `tenants:delete:approve`.
3. Organizational-unit scope is an additional restriction, not a replacement for tenant scope.
4. Frontend route guards are convenience controls; RPCs, Edge Functions, Storage policies, and RLS are authoritative.
5. A single canonical authorization service/function should resolve actor, tenant, role, permission, unit scope, entitlement, and resource ownership.

## 5. Tenant lifecycle

```text
DRAFT
  → PROVISIONING
  → DB_ROUTED
  → ACTIVE
  → SUSPENDED
  → RETIRE_REQUESTED
  → RETIRE_APPROVED
  → ARCHIVED
  → DELETED
```

| Transition | Authority |
|---|---|
| Create `DRAFT` | Platform Owner or Platform Admin |
| Lock configuration | Platform Admin |
| Activate | Invited Tenant Owner after verification and UAT |
| Suspend temporarily | Platform Admin; notify Platform Owner |
| Suspend beyond policy window | Platform Owner approval |
| Request retirement | Platform Admin or Platform Owner |
| Approve retirement | Platform Owner only |
| Archive after retention/grace period | Controlled workflow; Platform Owner oversight |
| Permanent deletion | Platform Owner only, with explicit confirmation and audit |

Retirement must be reversible during the grace period. Permanent deletion must not be the default response to an institution leaving.

## 6. Discovery, implementation, and handover

### Discovery

The platform and implementation teams collect:

- Institution identity and hierarchy
- Departments, campuses, and programs
- Required profile fields
- Forms and workflow variants
- Branding requirements
- Enabled modules
- Import formats and source data
- Approval and retention policies

### Provisioning

The Platform Admin creates the tenant and assigns an Implementation Admin. The system generates a tenant ID, applies a template blueprint, creates the invited Tenant Owner, and sends a verification link.

### Implementation

The Implementation Admin configures fields, templates, imports, module settings, and UAT. Their access is tenant-assigned and time-limited where practical.

### Handover

The Tenant Owner verifies identity, enrolls MFA, reviews the configuration, accepts the tenant, and activates it. Implementation access is reduced or revoked after handover unless the institution opens an approved support session.

## 7. Support and break-glass access

### Normal mode

Platform staff can see:

- Tenant status
- Configuration state
- Enabled modules
- Aggregate health and usage
- Import/job/system errors
- Platform-level audit events

They should not routinely see individual messages, applications, profiles, or giving records.

### Support session

- Platform staff requests access to a specific tenant and reason.
- Tenant Owner approves or denies.
- Session is scoped to tenant, module, and duration.
- Every action is logged.
- Session expires automatically and can be revoked.

### Break-glass

Used only for security incidents, legal obligations, or serious data corruption:

- Platform Owner approval is required where practicable.
- Access is time-limited.
- All reads and writes are logged.
- Tenant Owner is notified within the defined incident policy window.
- A post-incident review is required.

The existing `admin_impersonation_sessions` table can be extended for this purpose, but it must not be treated as proof that the workflow is complete.

## 8. Audit event contract

Create a canonical append-only `audit_events` table, or explicitly redesign `admin_actions` into that contract. Do not create a second ungoverned audit system.

Recommended fields:

```text
id
tenant_id nullable
scope_type: platform | tenant | cross_tenant | support_session | break_glass
actor_user_id
actor_platform_role nullable
actor_tenant_role nullable
action
module
resource_type
resource_id nullable
before_data nullable
after_data nullable
request_id nullable
created_at
```

Do not use `DEFAULT current_tenant_id()` for all audit rows. Platform, cross-tenant, background, and tenant-creation events require explicit trusted context.

Access:

- Tenant Owner: all tenant events
- Functional Admin: permitted module events
- Platform Admin: platform and aggregate operational events; tenant content only through approved support access
- Platform Owner: all events

Audit rows must be immutable. Sensitive payloads should be minimized or redacted; audit metadata should not become a duplicate database of personal data.

Retention should be configurable and approved as a legal/compliance policy. Seven years may be a business default for selected records, but it should not be treated as a universal legal requirement without review.

## 9. Tenant isolation migration

The migration must classify every table before editing policies.

### Tier 1: tenant-owned roots

Add explicit, non-null `tenant_id` after backfill to root entities such as:

- jobs
- companies
- events
- groups
- placement drives
- news
- support tickets
- giving campaigns
- tenant-owned configuration

### Tier 2: child records

Child tables may inherit tenant scope through a parent only where the parent relationship is mandatory, unambiguous, indexed, and covered by tested RLS. Examples include applications through jobs and RSVPs through events.

For high-risk or frequently queried tables, explicit `tenant_id` is preferred even if technically derivable. This improves query clarity, indexing, auditability, and protection against future relationship mistakes.

### Tier 3: user-owned records

Records linked to a user must validate the user’s active tenant membership. A profile relationship alone must not be assumed sufficient for every cross-tenant scenario.

### Tier 4: global catalogs

Shared feature definitions, packages, permissions, and template catalogs may remain global, with tenant-specific assignments and overrides stored separately.

Before enabling multi-tenancy:

1. Create at least two test tenants.
2. Backfill existing data into the default tenant.
3. Test wrong-tenant SELECT, INSERT, UPDATE, DELETE, Storage, Realtime, RPC, and Edge Function paths.
4. Verify views use secure-invoker behavior or are protected by access boundaries.
5. Run the repository DB health check.
6. Confirm all privileged functions derive and validate tenant context.
7. Enable the feature flag only after cross-tenant tests pass.

## 10. Admin invitation and ownership transfer

### Tenant Owner invitation

1. Platform Admin creates the tenant.
2. System sends a one-time verification/invitation link.
3. Invitee creates credentials and enrolls MFA.
4. Invitee reviews tenant configuration.
5. Invitee becomes `tenant_owner` after activation.

### Sub-admin invitation

1. Tenant Owner selects a role.
2. System sends a tenant-bound invitation.
3. Invitee accepts, verifies email, and enrolls MFA.
4. Membership becomes active.
5. The event is audited.

### Ownership transfer

- Current Tenant Owner initiates transfer.
- New owner accepts and enrolls MFA.
- Old owner becomes Tenant Admin or loses membership according to the transfer choice.
- Platform reassignment is permitted only with verification and audit evidence.

### Removal and last-owner guard

- Deactivate membership immediately.
- Preserve the user account unless separately deleted under policy.
- Never remove the last Tenant Owner without a transfer or Platform Owner-approved recovery flow.

## 11. Pricing and packaging boundary

This architecture intentionally does not decide pricing.

The control plane should support:

```text
tenant
  → module entitlements
  → package/add-on assignments
  → usage measurements
  → billing contract
```

Do not use alumni/student population as a technical access limit. If user counts matter commercially later, measure them separately from authorization. A tenant may receive all modules, selected modules, or future add-ons without changing the underlying tenant model.

## 12. Phased implementation after approval

| Phase | Scope | Exit gate |
|---|---|---|
| 0 | Approve this architecture | Founder decision recorded |
| 1 | Role/permission catalog and platform memberships | Permission matrix tested |
| 2 | Tenant lifecycle state machine | Destructive transitions approval-tested |
| 3 | Canonical audit event contract | Immutable, tenant-scoped audit tests pass |
| 4 | Support and break-glass sessions | Expiry, approval, revocation, and audit verified |
| 5 | Tenant-owned root tables | Backfill and wrong-tenant tests pass |
| 6 | Child-table and user-scope policies | Cross-tenant RLS matrix passes |
| 7 | Invitation and ownership transfer | Last-owner and recovery tests pass |
| 8 | Tenant owner and functional-admin UI | Role journeys pass in runtime tests |
| 9 | Enable multi-tenant flag | Security and release gate approved |

No package-builder, pricing, or broad UI work should become a dependency for Phase 1 tenant authorization.

## 13. Open founder decisions

Recommended defaults are shown below.

| Decision | Recommended default |
|---|---|
| Platform role storage | Separate `platform_memberships` model |
| Tenant role storage | `tenant_memberships` plus role catalog |
| Legacy `admin`/`super_admin` | Compatibility migration, then deprecate ambiguity |
| Audit storage | Canonical `audit_events`; compatibility view for legacy logs |
| Support approval | Tenant Owner approval; Platform Owner break-glass exception |
| Tenant retirement | Platform Owner approval |
| Hard deletion | Platform Owner only after archive/retention workflow |
| Admin MFA | Required for all platform and tenant admin roles |
| Admin count | No alumni-count cap; configurable seat policy later |
| Pricing | Deferred; keep entitlements and usage measurements separate |

## Verdict

**CONDITIONAL PASS for architecture design.** The operating model is approved in principle, but implementation must wait for founder confirmation of the open decisions and a complete table-by-table tenant isolation matrix.

## Handoff packet

- **From:** Product and architecture discovery
- **To:** Founder Owner → SaaSArchitect + DatabaseRLS + SecurityAudit + QAEngineer
- **Scope:** Platform/tenant roles, lifecycle, implementation handover, support access, audit events, isolation, invitations, and pricing boundary
- **Files changed:** This document only
- **Database changes:** None
- **Application changes:** None
- **Must verify next:** Live schema, migration state, current RLS, Edge Functions, Storage policies, Realtime channels, and two-tenant test strategy
- **Must not do next:** Add global enum roles, enable `multi_tenant_enabled`, or run broad migrations before the table classification and approval gate
