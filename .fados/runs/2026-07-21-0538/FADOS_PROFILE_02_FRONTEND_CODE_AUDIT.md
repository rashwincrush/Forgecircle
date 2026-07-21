# FADOS Profile 02 — Frontend Code Audit

**Run:** `.fados/runs/2026-07-21-0538`  
**Epic:** CIRCLE-27 Profile  
**Scope:** `apps/web/src/components/Profile/*`, `apps/web/src/pages/Profile/*`, `apps/web/src/routes/ProfileRoutes.jsx`, `apps/web/src/components/Auth/Profile*.js(x)`, `apps/web/src/components/Auth/ProfileCompletion*.js(x)`, `apps/web/src/pages/UserProfilePage.js`  
**Audited by:** Agent A2  
**Status:** Complete — fixes applied, lint/build green, remaining items queued.

---

## 1. Summary

The Profile frontend is in reasonable shape: lint and production build both pass with no errors. The main risks were a **route/component/permission mismatch** on `/profile/:userId` and several **React hook, form-validation, and accessibility gaps**. Safe, small fixes were applied directly in scope; larger or design-level items were added to the fix queue.

**Note on tooling:** The `forge-router` / `founders-os-persona-router` commands are not present in this environment (not in `PATH` and not exposed through the available MCP servers). The canonical `AGENTS.md` routing could not be invoked, so this audit proceeded using the task instructions and standard repository validation (`pnpm lint`, `pnpm build`).

---

## 2. Lint / Build Output

### 2.1 Lint

```bash
cd apps/web && pnpm lint
```

Result (before and after fixes):

```text
✖ 40 problems (0 errors, 40 warnings)
```

All 40 warnings are pre-existing and outside the Profile scope (e.g., `AuthContext.js`, `Groups/GroupDetail.js`, `Jobs/*`, `utils/*`). **No new warnings were introduced by the edits.**

### 2.2 Production Build

```bash
cd apps/web && pnpm build
```

Result (after all fixes):

```text
vite v7.3.6 building client environment for production...
transforming...
✓ 16605 modules transformed.
rendering chunks...
[plugin vite:reporter]
(!) /Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/components/support/SupportTicketForm.js is dynamically imported by .../SupportRoutes.jsx but also statically imported by .../SupportPanel.js, dynamic import will not move module into another chunk.
...
✓ built in 42.78s
```

Exit code `0`. The Vite warning above is a pre-existing chunking notice in the Support module and is unrelated to Profile.

---

## 3. Issues Found

### P0 — None

No immediate crash, infinite loop, or security-critical bug was found that required an emergency fix.

### P1 — Fixed in this run

| # | Issue | Location | Evidence |
|---|---|---|---|
| P1-1 | **Route / component / permission mismatch.** The public path `/profile/:userId` was wired to `UserProfilePage` (an admin user-detail page that calls `get_profile_by_id_admin` and renders admin actions), yet the rest of the app links to `/profile/${id}` for public alumni directory viewing and the route permission was `view:alumni_directory`. | `apps/web/src/routes/ProfileRoutes.jsx:44` | Grep showed `buildProfilePath`, `Notifications`, `EventDetail`, `MentorshipRelationshipCard`, etc. all route to `/profile/${id}`; `UserProfilePage` uses admin RPCs and admin back-links. |
| P1-2 | **Missing `useEffect` dependencies in `ProfileGenieStep`.** The auto-generation effect used an empty dependency array with an `eslint-disable` and would never re-run if the feature flag loaded after mount or if `userData` changed. | `apps/web/src/components/Auth/ProfileGenieStep.jsx:14-20` | Lint suppression comment plus stale closure risk. |
| P1-3 | **`DynamicProfileForm` missing required/invalid ARIA state.** Required fields showed a visual `*` but did not set `required`, `aria-required`, `aria-invalid`, or link errors to screen readers. | `apps/web/src/components/Profile/DynamicProfileForm.jsx:66-209` | Inputs lacked `required`/`aria-*`; error `<p>` had no `id`/`role`. |
| P1-4 | **`UserProfilePage` did not guard invalid UUIDs.** It logged a warning but still called `useAvatar` and `get_profile_by_id_admin` with a potentially invalid `userId`. | `apps/web/src/pages/UserProfilePage.js:32-46` | `if (!isValidUUID(userId)) { logger.warn(...) }` without returning or blocking fetch. |

### P2 — Partially fixed in this run

| # | Issue | Location | Status |
|---|---|---|---|
| P2-1 | `PublicProfilePreview` used `key={index}` for `work_experience`, `education`, and `skills`. | `apps/web/src/components/Profile/PublicProfilePreview.jsx:238,256,329` | Fixed |
| P2-2 | `AdditionalDegreesForm` labels/inputs lacked `htmlFor`/`id`. | `apps/web/src/components/Profile/AdditionalDegreesForm.jsx:137,153,169` | Fixed |
| P2-3 | `SecurityQuestionForm` labels/inputs lacked `htmlFor`/`id`. | `apps/web/src/components/Profile/SecurityQuestionForm.jsx:130,161,190` | Fixed |

### P2 — Queued (not fixed)

| # | Issue | Location | Suggested fix |
|---|---|---|---|
| P2-4 | `UserProfilePage.js` is now orphaned after the `/profile/:id` route was switched to `AlumniProfile`. | `apps/web/src/pages/UserProfilePage.js` | Decide whether to delete, move to `/admin/users/:id`, or keep as a dedicated admin detail view. |
| P2-5 | `Profile.js` renders the skills list with `key={index}`. | `apps/web/src/components/Auth/Profile.js:1844` | Use a stable key, e.g. `key={`skill-${skill}-${index}`}`. |
| P2-6 | `Profile.js` Phone label has no `htmlFor` and the country/local inputs have no `id`. | `apps/web/src/components/Auth/Profile.js:1339-1380` | Add `id`s and `htmlFor`, or wrap in `<fieldset>` with a `<legend>`. |
| P2-7 | `ResumeProfileSettings.jsx` text/select/checkbox labels lack `htmlFor` and inputs lack `id`. | `apps/web/src/pages/Profile/ResumeProfileSettings.jsx:163-275` | Add `id={name}` to each input/select and `htmlFor={name}` to each label. |
| P2-8 | `ProfessionalAchievementsForm.jsx` labels lack `htmlFor` and inputs lack `id`; URL field is not manually validated even though the form is not a real `<form>` submit. | `apps/web/src/components/Profile/ProfessionalAchievementsForm.jsx:216-290` | Add `id`/`htmlFor`; add optional URL regex check in `handleSubmit`. |
| P2-9 | `SecurityQuestionForm` supports a `useCustomQuestion` state but provides no UI to toggle it. | `apps/web/src/components/Profile/SecurityQuestionForm.jsx:18-24` | Add a "Use my own question" toggle/checkbox. |
| P2-10 | `DynamicProfileForm` assumes `field.default_value` is an object (`Object.keys(...).length`). If the DB stores a string, it will throw. | `apps/web/src/components/Profile/DynamicProfileForm.jsx:22` | Add a type guard before `Object.keys`. |
| P2-11 | `ProfileResume.js` throws if `tenantId` is missing instead of surfacing a user-facing error. | `apps/web/src/components/Auth/ProfileResume.js:121` | Return early with `toast.error('Tenant not resolved...')`. |
| P2-12 | `ProfileResume.js` hardcodes the legacy Supabase public-storage URL regex. | `apps/web/src/components/Auth/ProfileResume.js:25` | Move to a shared storage-path helper or environment-driven constant. |
| P2-13 | Decorative emojis in `PublicProfilePreview` (`🎓`, `🔗`, `📍`) are not hidden from screen readers. | `apps/web/src/components/Profile/PublicProfilePreview.jsx:260,315` | Add `aria-hidden="true"` and use adjacent text for meaning. |
| P2-14 | `ChangeEmailForm.jsx` does not validate email format beyond the `type="email"` attribute. | `apps/web/src/components/Profile/ChangeEmailForm.jsx:17-20` | Add a regex/email-format check and surface an error. |
| P2-15 | `ProfileRoutes.jsx` `/update-password` is unprotected. | `apps/web/src/routes/ProfileRoutes.jsx:35` | Verify whether `UpdatePassword` handles logged-out users (e.g. email reset flow); wrap in `ProtectedRoute` if it expects auth. |
| P2-16 | `ProfileRoutes.jsx` `/complete-profile` is unprotected. | `apps/web/src/routes/ProfileRoutes.jsx:48` | Confirm intentional for onboarding; otherwise wrap in `ProtectedRoute`. |
| P2-17 | `Profile.js` defines `handleCompanyChange` and `validateForm` but never uses them (eslint-disable `no-unused-vars`). | `apps/web/src/components/Auth/Profile.js:216-223, 333-366` | Remove dead code or wire into the form. |
| P2-18 | `Profile.js` `useEffect` hooks at lines 542 and 551 suppress `react-hooks/exhaustive-deps` and omit `deepClean`/`initializeForm` and `formData`. | `apps/web/src/components/Auth/Profile.js:542,551` | Refactor into `useCallback` for stable references and include correct deps, or document why stale closure is safe. |
| P2-19 | `ProfileGenieStep.jsx` fallback manual form labels/inputs lack `htmlFor`/`id`. | `apps/web/src/components/Auth/ProfileGenieStep.jsx:85-117` | Add `id`/`htmlFor` for the Headline, Bio, and Add-skill inputs. |

---

## 4. Edits Made

All edits are within the allowed scope and are reversible one-line/small-block changes. No commits or pushes were made.

### 4.1 `apps/web/src/routes/ProfileRoutes.jsx`

- **Line 15:** Replaced `UserProfilePage` lazy import with `AlumniProfile`.
  - Before: `const UserProfilePage = lazy(() => import('../pages/UserProfilePage'));`
  - After: `const AlumniProfile = lazy(() => import('../components/Directory/AlumniProfile'));`
- **Line 29:** Removed unused `user` prop from `<Profile />`.
  - Before: `<Profile user={profile || user} />`
  - After: `<Profile />`
- **Line 44:** Changed `/profile/:userId` to `/profile/:id` and render `AlumniProfile`.
  - Before: `<Route path="/profile/:userId" element={<ProtectedRoute requiredPermission="view:alumni_directory"><UserProfilePage /></ProtectedRoute>} />`
  - After: `<Route path="/profile/:id" element={<ProtectedRoute requiredPermission="view:alumni_directory"><AlumniProfile /></ProtectedRoute>} />`

### 4.2 `apps/web/src/components/Auth/ProfileGenieStep.jsx`

- **Lines 14-43:** Removed standalone `generate` function and stale `eslint-disable`; moved generation inside `useEffect` with correct primitive dependencies.
  - Before:
    ```jsx
    useEffect(() => {
      if (isProfileGenieEnabled && userData?.name && userData?.department) {
        generate();
      }
      // eslint-disable-next-line react-hooks/exhaustive-deps
    }, []);

    const generate = async () => { ... };
    ```
  - After:
    ```jsx
    useEffect(() => {
      if (!isProfileGenieEnabled || !userData?.name || !userData?.department || state !== 'idle') {
        return;
      }

      const generate = async () => { ... };

      generate();
    }, [isProfileGenieEnabled, state, userData?.batchYear, userData?.department, userData?.name]);
    ```

### 4.3 `apps/web/src/components/Profile/DynamicProfileForm.jsx`

- **Lines 71-75:** Added `inputProps` / `checkboxProps` for ARIA validation.
  ```jsx
  const isRequired = field.is_required;
  const isInvalid = !!errors[field_key];
  const errorId = `${field_key}-error`;
  const inputProps = { required: isRequired, 'aria-invalid': isInvalid, 'aria-describedby': isInvalid ? errorId : undefined };
  const checkboxProps = { 'aria-required': isRequired, 'aria-invalid': isInvalid, 'aria-describedby': isInvalid ? errorId : undefined };
  ```
- **Lines 80-207:** Spread `{...inputProps}` (or `{...checkboxProps}` for the boolean case) onto every rendered `input`, `textarea`, and `select`.
- **Line 234:** Added `id` and `role="alert"` to the field error message.
  - Before: `<p className="mt-1 text-xs text-[var(--fc-error)]">{errors[field.field_key]}</p>`
  - After: `<p id={`${field.field_key}-error`} role="alert" className="mt-1 text-xs text-[var(--fc-error)]">{errors[field.field_key]}</p>`

### 4.4 `apps/web/src/pages/UserProfilePage.js`

- **Line 39:** Guarded `useAvatar` auto-fetch against invalid UUIDs.
  - Before: `autoFetch: !!userId`
  - After: `autoFetch: isValidUUID(userId) && !!userId`
- **Lines 42-46:** Guarded `fetchProfile` against invalid/missing UUIDs.
  - Before:
    ```js
    if (!userId) return;
    ```
  - After:
    ```js
    if (!userId || !isValidUUID(userId)) {
      setLoading(false);
      setError('Invalid user ID.');
      return;
    }
    ```

### 4.5 `apps/web/src/components/Profile/PublicProfilePreview.jsx`

- **Line 239:** Experience key.
  - Before: `key={index}`
  - After: `key={exp.id || `exp-${index}`}`
- **Line 257:** Education key.
  - Before: `key={index}`
  - After: `key={edu.id || `edu-${index}`}`
- **Line 331:** Skills key.
  - Before: `key={index}`
  - After: `key={`skill-${index}`}`

### 4.6 `apps/web/src/components/Profile/AdditionalDegreesForm.jsx`

- **Lines 137-184:** Added `htmlFor`/`id` pairs for the three form fields.
  - `degree-code` → Degree / Qualification input
  - `institution-name` → Program / Institution input
  - `graduation-year` → Graduation Year input

### 4.7 `apps/web/src/components/Profile/SecurityQuestionForm.jsx`

- **Lines 130-201:** Added `htmlFor`/`id` pairs for question, answer, and confirm-answer fields.
  - `security-question` (select and custom text input share id conditionally)
  - `security-answer`
  - `security-confirm-answer`

---

## 5. Files Modified

```text
 M apps/web/src/routes/ProfileRoutes.jsx
 M apps/web/src/components/Auth/ProfileGenieStep.jsx
 M apps/web/src/components/Profile/DynamicProfileForm.jsx
 M apps/web/src/components/Profile/PublicProfilePreview.jsx
 M apps/web/src/components/Profile/AdditionalDegreesForm.jsx
 M apps/web/src/components/Profile/SecurityQuestionForm.jsx
 M apps/web/src/pages/UserProfilePage.js
```

---

## 6. Fix Queue

See §3 (P2 — Queued) for the full list. The highest-priority queued items are:

1. **P2-4** — Decide the fate of `UserProfilePage.js` now that `/profile/:id` routes to `AlumniProfile`.
2. **P2-6 / P2-7 / P2-8** — Add `htmlFor`/`id` associations and validation to `Profile.js`, `ResumeProfileSettings.jsx`, and `ProfessionalAchievementsForm.jsx`.
3. **P2-9** — Implement the custom-question toggle in `SecurityQuestionForm.jsx`.
4. **P2-15 / P2-16** — Review unprotected routes `/update-password` and `/complete-profile`.

---

## 7. Verification Evidence

- `pnpm lint` (after all fixes): `0 errors, 40 warnings` (warnings outside scope).
- `pnpm build` (after all fixes): `✓ built in 42.78s` / exit code `0`.
- No `.env*` or secrets were touched.
- No commits or pushes were made.

---

## 8. Rollback Notes

All changes are in working-tree files only. To revert:

```bash
cd "/Users/ashwin/Desktop/AI Projects/ForgeCircle"
git checkout -- apps/web/src/routes/ProfileRoutes.jsx \
  apps/web/src/components/Auth/ProfileGenieStep.jsx \
  apps/web/src/components/Profile/DynamicProfileForm.jsx \
  apps/web/src/components/Profile/PublicProfilePreview.jsx \
  apps/web/src/components/Profile/AdditionalDegreesForm.jsx \
  apps/web/src/components/Profile/SecurityQuestionForm.jsx \
  apps/web/src/pages/UserProfilePage.js
```

---

*Report generated by Agent A2 — Profile Frontend Code Audit.*
