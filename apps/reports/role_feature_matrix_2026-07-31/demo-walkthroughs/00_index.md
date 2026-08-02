# Role-by-Role, Module-by-Module Demo Walkthroughs

Generated from the role-feature matrix and the **Live Production UI/UX Inspection & Error Fix Playbook**.

Each role has its own folder. Inside each folder you will find:
- `00_intro.md` — role setup, environment checks, cross-functional capabilities, known gaps, logout
- `<module>.md` — one module at a time: sub-modules, demo steps, UI/UX inspection, console-error checkpoints, and feature-catalog sub-features

## Roles

- **Platform Owner** (`platform_owner`) — [`platform-owner/00_intro.md`](platform-owner/00_intro.md)
- **Platform Admin** (`platform_admin`) — [`platform-admin/00_intro.md`](platform-admin/00_intro.md)
- **CSM** (`customer_success_manager`) — [`customer-success-manager/00_intro.md`](customer-success-manager/00_intro.md)
- **AM** (`account_manager`) — [`account-manager/00_intro.md`](account-manager/00_intro.md)
- **IO** (`implementation_officer`) — [`implementation-officer/00_intro.md`](implementation-officer/00_intro.md)
- **Platform Support** (`platform_support`) — [`platform-support/00_intro.md`](platform-support/00_intro.md)
- **Student** (`student`) — [`student/00_intro.md`](student/00_intro.md)
- **Alumni** (`alumni`) — [`alumni/00_intro.md`](alumni/00_intro.md)
- **Employer** (`employer`) — [`employer/00_intro.md`](employer/00_intro.md)
- **Placement Officer** (`placement_officer`) — [`placement-officer/00_intro.md`](placement-officer/00_intro.md)
- **Program Admin** (`admin`) — [`admin/00_intro.md`](admin/00_intro.md)
- **Institute Admin** (`tenant_admin`) — [`tenant-admin/00_intro.md`](tenant-admin/00_intro.md)
- **Institute Owner** (`institute_owner`) — [`institute-owner/00_intro.md`](institute-owner/00_intro.md)

## Running a demo

1. `pnpm dev:web` (or ensure Vite is on `:3000`)
2. For an automated run:
   ```bash
   cd apps/web
   npx playwright test --config=playwright.demo.config.ts tests/e2e/demo/<role>-live-demo.spec.ts
   ```
3. For a manual run, follow the per-module `.md` files in order.

## Global canonical source gaps

- platform_owner platform role lacks `profile.settings.access`; profile/privacy routes may be hidden.
- platform_admin platform role lacks `profile.settings.access`; profile/privacy routes may be hidden.
- customer_success_manager platform role lacks `profile.settings.access`; profile/privacy routes may be hidden.
- account_manager platform role lacks `profile.settings.access`; profile/privacy routes may be hidden.
- implementation_officer platform role lacks `profile.settings.access`; profile/privacy routes may be hidden.
- platform_support platform role lacks `profile.settings.access`; profile/privacy routes may be hidden.
- student seed lacks `notifications.access`; notifications nav may be hidden.
- alumni seed lacks `notifications.access`; notifications nav may be hidden.
- employer seed lacks `notifications.access`; notifications nav may be hidden.
- placement_officer seed lacks `jobs.manage` (test expectation).
- admin seed lacks `mentorship.request`; mentorship nav may be hidden.
- tenant_admin seed lacks `mentorship.request`; mentorship nav may be hidden.
- institute_owner seed lacks `placement_drives.manage`; placement module sidebar may be empty.
- institute_owner seed lacks `mentorship.request`; mentorship nav may be hidden.
- institute_owner seed lacks `notifications.access`; notifications nav may be hidden.
- No canonical role is currently granted `data.*` upload/download/export/import permissions.