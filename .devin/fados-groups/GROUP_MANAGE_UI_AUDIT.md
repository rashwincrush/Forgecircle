# Group Manage Page — Deep UI/UX Audit

**Date:** 2026-06-14
**File:** `frontend/src/pages/GroupManage.jsx`
**Lines:** 1,639
**Personas:** @UIUXAudit + @SaaSArchitect + @ProductManager + @QAEngineer + @FounderCEO

---

## Executive Summary

The Group Manage page is a 1,639-line monolithic component that violates every principle of modern React UX architecture. It forces admins to click through collapsible sections to access basic information, presents member data in oversized card grids that hide most of the directory, and mixes 6 distinct functional areas (settings, members, pending, invite, stats, danger zone) into a single vertical scroll with no spatial separation. The result feels "clumsy" because it requires excessive scrolling, excessive clicking, and provides no clear visual hierarchy.

---

## @UIUXAudit — Design & Interaction Findings

### 1. Information Architecture Failure (Severity: Critical)
The page presents 6 functional areas as a single vertical stack:
1. Group Overview (stats cards)
2. Basic Information (form)
3. Privacy & Restrictions (toggle)
4. Pending Join Requests (collapsible)
5. Member Directory + Invite (collapsible)
6. Danger Zone (collapsible)

**Problem:** There is no spatial grouping. Settings, members, and destructive actions are all treated as equals. On a typical laptop, the user can see only 2-3 of these areas without scrolling.

### 2. Collapsible Section Overload (Severity: Critical)
3 of the 6 functional areas are collapsed by default or auto-collapsed. The user must click to expand:
- Pending Requests (collapsed when empty, expanded when present)
- Members (open by default but collapsible)
- Danger Zone (collapsed by default)

**Problem:** The #1 admin action is managing members. It should be immediately visible, not hidden behind a click. Pending requests are urgent — they should never be collapsed.

### 3. Member Card Bloat (Severity: High)
Each member is rendered as a `grid-cols-1 sm:grid-cols-2` card with:
- 56x56px avatar
- Full name, role label, "Group Administrator" subtitle
- Status banners
- Action buttons (Demote, Promote, Remove)

**Problem:** On a 13" laptop, you see 4 members. A group with 50 members requires 12+ screenfuls of scrolling. Member management should be a compact table/list view.

### 4. No Desktop Navigation (Severity: High)
The only navigation is a mobile tab switcher (`Settings | Members`) that is `hidden lg:block` on desktop. On desktop, there is NO navigation — just an endless vertical scroll.

**Problem:** Desktop users (the primary admin audience) have no way to jump to a section. They must scroll through the entire page.

### 5. Stats Buried (Severity: Medium)
Group Overview (members count, admin count, pending count) is rendered as 3 small cards inside a section that sits below the header and above settings.

**Problem:** These are the most glanceable pieces of information. They should be in the page header or sidebar, not mid-page.

### 6. Invite Form Interrupts Member List (Severity: Medium)
The invite form is embedded inside the Members collapsible section, above the member directory.

**Problem:** The invite form takes visual priority over the member list. It should be a clear CTA that expands or opens a modal, not a permanent form block.

### 7. Danger Zone at the Bottom (Severity: Low-Medium)
Destructive actions (Archive, Leave) are at the very bottom of the page.

**Problem:** By the time an admin scrolls here, they may have forgotten why they came. Destructive actions should be reachable but not dominant.

---

## @SaaSArchitect — Code Architecture Findings

### 1. 1,639-Line Monolith (Severity: Critical)
A single component with 30+ `useState` hooks, inline JSX IIFEs, inline skeletons, inline tooltips, inline dialog logic, inline member card rendering.

**Problem:** Untestable. Unmaintainable. Any change risks breaking unrelated functionality. Code review is nearly impossible.

### 2. Inline Filtering on Every Render (Severity: High)
```jsx
{(() => {
  const filteredAdmins = members.filter(...);
  const displayedAdmins = filteredAdmins.slice(0, displayLimit);
  return displayedAdmins.length > 0 && (
    <div>...</div>
  );
})()}
```

This pattern appears 4+ times. Filters re-run on every render. No `useMemo`.

### 3. Dialog Logic Inline (Severity: Medium)
Confirmation dialog JSX (~120 lines), focus trap logic, and click handlers are all inside the main render.

### 4. Leave Dialog Mixed with Leave Button (Severity: Medium)
The `LeaveConfirmationDialog` is imported but the dialog management (`isLeaveDialogOpen`, `dialogRef`, `previousFocusRef`) is part of the main component state.

---

## @ProductManager — Workflow Findings

### 1. Default View is Settings (Severity: High)
On mobile, `activeTab` defaults to `'settings'`. On desktop, there is no tab — but the page renders Settings first.

**Problem:** The most common admin workflow is "check pending requests, approve/deny, check member list." Settings changes are rare. The default should be Members.

### 2. Pending Requests Hidden (Severity: Critical)
Pending requests are inside a collapsible section inside the Members tab/block. A site admin has to:
1. Scroll/find the Members section
2. Click to expand Pending Requests
3. Review and act

**Problem:** Pending requests are time-sensitive. They should be the first thing an admin sees when there are any.

### 3. No Quick Actions (Severity: Medium)
No way to bulk-approve, bulk-reject, or bulk-invite. Each action requires individual clicks.

### 4. Missing "Recent Activity" (Severity: Low)
Admins have no visibility into what's happening in the group. No recent posts, no recent joins, no recent activity log.

---

## @QAEngineer — Testability Findings

### 1. No Test Selectors (Severity: High)
Zero `data-testid` attributes on any interactive element. E2E tests must rely on brittle text matching.

### 2. Single Component = Single Test Target (Severity: High)
Cannot unit test member card rendering, settings form validation, or invite logic independently.

### 3. Inline State Transitions Untestable (Severity: Medium)
`sectionStates.pending`, `sectionStates.members`, `sectionStates.dangerZone` — these control UI visibility but are not tied to URL state or query params.

---

## @FounderCEO — Strategic Findings

### 1. This Page Is Your Admin Experience
Group admins and site admins are power users. A clumsy admin experience creates churn. This page is where retention happens or breaks.

### 2. Perceived Performance
The page loads everything at once (group, members, pending, avatars). For a large group, this feels slow.

### 3. Trust & Safety
The Danger Zone being at the bottom, hidden in a collapsible, feels dangerous. Destructive actions should be clearly labeled and require explicit confirmation, but they shouldn't be buried.

---

## Redesign Proposal

### Philosophy: "Admin Dashboard, Not Admin Scroll"

Transform the page from a vertical scroll into a **sidebar-navigated admin dashboard**:

```
┌────────────────────────────────────────────────────────────┐
│ ← Back to Group    Group Name    [Public] [Site Admin]  │  ← Header
├────────┬─────────────────────────────────────────────────┤
│        │                                                  │
│  📊    │  [Tab Content Area]                              │
│Overview│                                                  │
│  👥    │  - Members (default): Compact table/list         │
│Members │  - Pending: Inline cards with approve/reject      │
│  ⚙️    │  - Settings: Clean form, save button             │
│Settings│  - Danger Zone: Red-bordered panel               │
│  🚨    │                                                  │
│Danger  │                                                  │
│        │                                                  │
└────────┴─────────────────────────────────────────────────┘
```

### Key Changes

1. **Sidebar Navigation (desktop)** — 4 items: Overview/Dashboard (default), Members, Settings, Danger Zone
2. **Top Tabs (mobile)** — Same 4 items, horizontal scrollable tabs
3. **Members Tab:**
   - Compact table rows (avatar 32x32, name, role, actions)
   - Invite as a floating action button or top-right CTA
   - Search + filter above the table
   - Pagination or infinite scroll
4. **Pending Tab:**
   - Dedicated tab with badge count
   - Card-based layout (appropriate for small numbers)
   - Auto-redirect here if pending.length > 0 on first load
5. **Settings Tab:**
   - Clean form layout with clear sections
   - Name, Description, Tags in one section
   - Privacy toggle in its own card
   - Save Changes sticky at bottom
6. **Danger Zone Tab:**
   - Red-bordered card
   - Archive and Leave as separate cards
   - Explicit confirmation required
7. **Overview/Dashboard Tab (default):**
   - Large stat cards (Members, Admins, Pending, Posts)
   - Recent activity preview (if available)
   - Quick actions: Invite, Edit Settings, View Group
8. **Extract Sub-Components:**
   - `GroupManageLayout` — sidebar + content area
   - `MembersTab` — table + search + invite
   - `PendingTab` — pending request cards
   - `SettingsTab` — form
   - `DangerZoneTab` — destructive actions
   - `MemberRow` — compact member table row
   - `PendingCard` — pending request card
   - `GroupHeader` — back link + title + badges

### File Structure After Redesign

```
frontend/src/pages/GroupManage/
├── index.jsx          # Main page, layout, routing between tabs
├── GroupHeader.jsx    # Back link, title, badges, stats pills
├── OverviewTab.jsx    # Stats cards, quick actions
├── MembersTab.jsx     # Member table, search, filter, invite modal
├── PendingTab.jsx     # Pending request cards
├── SettingsTab.jsx    # Group settings form
├── DangerZoneTab.jsx  # Archive, Leave
├── MemberRow.jsx      # Compact table row for member
├── PendingCard.jsx    # Card for pending request
├── InviteModal.jsx    # Modal for inviting members
└── hooks/
    └── useGroupManage.js  # Data loading, mutations, state
```

### State Management

Move data loading and mutations into a custom hook:
- `useGroupManage(groupId)` — loads group, members, pending, manages all mutations
- Each tab receives data via props, no prop drilling
- URL-based tab state: `/groups/:id/manage?tab=members`

### Performance

- `useMemo` for filtered members
- `useCallback` for all handlers
- Lazy load tab content (code split if needed)
- Avatars load with `useAvatars` hook (already implemented)

### Accessibility

- Sidebar nav uses `role="tablist"` / `role="tab"` / `role="tabpanel"`
- Focus management on tab switch
- `aria-current="page"` for active nav item
- All interactive elements have `data-testid`

---

## Migration Strategy

**Phase 1: Extract Hook** — Move all data logic to `useGroupManage.js` without changing UI
**Phase 2: Extract Components** — Create `GroupHeader`, `MembersTab`, `SettingsTab`, `DangerZoneTab`, `PendingTab`
**Phase 3: Add Sidebar Navigation** — Implement tab-based layout
**Phase 4: Polish** — Add animations, responsive refinements, test selectors
**Phase 5: Test** — E2E regression test

**Risk:** Low. This is a pure refactor with no API changes. The same RPCs, same RLS, same data shapes.

---

*Generated by FADOS V4 Persona Council*
*@UIUXAudit + @SaaSArchitect + @ProductManager + @QAEngineer + @FounderCEO*
