# Audit 2-5: Functional, Content, Error Handling, Form Validation

## Audit 2: Functional — 8 Findings

### FUNC-001 [P1]: Bulk tenant action has no confirmation dialog
**File:** `PlatformHealthDashboard.jsx:91-112`
**Issue:** Bulk activate/suspend executes without confirmation
**Fix:** Add `window.confirm()` before calling `handleBulkAction`

### FUNC-002 [P2]: Feature flag toggle has no optimistic update
**File:** `TenantDetailPage.jsx:259-285`
**Issue:** UI waits for API response before reflecting toggle change
**Fix:** Update local state immediately, rollback on error

### FUNC-003 [P3]: Remove tenant member error lacks context
**File:** `PlatformUsersPage.jsx:159-172`
**Fix:** Include tenant name in error toast

### FUNC-004 [P3]: Owner email validation is optional
**File:** `TenantSetupWizard.jsx:369-371`
**Issue:** Tenant can be created without owner email
**Fix:** Make owner email required if field is shown

### FUNC-005 [P4]: Users list empty state has no CTA
**File:** `PlatformUsersPage.jsx:337-338`
**Fix:** Add "Invite User" button in empty state

### FUNC-006 [P4]: Packages list empty state has no CTA
**File:** `PlatformPackagesPage.jsx:280-285`
**Fix:** Add "Create Package" button in empty state

### FUNC-007 [P4]: TemplateStudio tabs are read-only
**File:** `TemplateStudio.jsx:99-449`
**Note:** Appears intentional (read-only reference view)

### FUNC-008 [P2]: Modal doesn't clear errors on typing
**File:** `PackageEditorModal.jsx:114-137`
**Fix:** Clear field error on change

---

## Audit 3: Content — 8 Findings

### CONTENT-001 [P2]: Hardcoded route `/admin/super-admin` in cancel button
**File:** `PlatformTenantSetupPage.jsx:440`
**Fix:** Change to `/platform/tenants`

### CONTENT-002 [P2]: Hardcoded route `/admin/tenants` in success redirect
**File:** `PlatformTenantSetupPage.jsx:195`
**Fix:** Change to `/platform/tenants`

### CONTENT-003/004 [P3]: Hardcoded discipline filter options duplicated
**File:** `TemplateStudio.jsx:289-296, 393-400`
**Fix:** Fetch from `disciplines` table or use shared constant

### CONTENT-005 [P3]: Developer jargon in empty state
**File:** `PlatformHealthDashboard.jsx:211`
**Issue:** "Tenant health summaries will appear here once the RPC is available."
**Fix:** "Tenant health summaries will appear here once data is available."

### CONTENT-006 [P3]: Inconsistent terminology "institute_owner" vs "tenant"
**File:** `TenantSetupWizard.jsx:238`
**Fix:** Use "tenant_owner" for consistency

### CONTENT-007 [P4]: Empty state copy not actionable
**File:** `PlatformPackagesPage.jsx:283`
**Fix:** "No packages found. Create your first package to get started."

### CONTENT-008 [P4]: Inconsistent ellipsis in loading states
**File:** `TemplateStudio.jsx:122, 198, 277, 381`
**Fix:** Standardize ellipsis usage

---

## Audit 4: Error Handling — 20 Findings

### ERR-001 [P1]: PackageEditorModal.handleSubmit unhandled await
**File:** `PackageEditorModal.jsx:114-137`
**Issue:** `await onSave()` not in try/catch. `setSaving(false)` never runs on failure.
**Fix:**
```javascript
try {
  await onSave(payload, changes);
} catch (err) {
  toast.error('Could not save package.');
} finally {
  setSaving(false);
}
```

### ERR-002 through ERR-008 [P2]: No 401/403 auth error handling
**Files:** PlatformHealthDashboard, PlatformPackagesPage, PlatformUsersPage (3 handlers), TenantDetailPage, TenantSetupWizard
**Issue:** Session expiry shows generic error without redirect to login
**Fix:** Check `err.status === 401 || err.status === 403`, redirect to `/login`

### ERR-009 [P3]: Package save has no atomic rollback
**File:** `PlatformPackagesPage.jsx:142-174`
**Issue:** Sequential feature updates — partial failure leaves inconsistent state
**Fix:** Collect errors, show summary, or use DB transaction

### ERR-010 [P3]: Partial data load has no visual indication
**File:** `PlatformUsersPage.jsx:51-90`
**Fix:** Show warning banner when some data fails to load

### ERR-011/012 [P3]: No inline error state with retry
**Files:** TemplateStudio tabs, TenantListPage
**Fix:** Add error state with retry button

### ERR-013 [P4]: Silent error in getTenantMemberships profile fetch
**File:** `api/tenants.js:51-70`
**Fix:** Log the error

### ERR-014 [P4]: Timeout error not distinguished from other errors
**File:** `PlatformDashboard.jsx:102-119`
**Fix:** Show "Request timed out" message for timeout errors

### ERR-015 [P4]: No server validation error mapping to form fields
**File:** `PackageEditorModal.jsx`
**Fix:** Map duplicate key errors to field-specific messages

### ERR-016 [P4]: Owner invitation failure lacks specific reason
**File:** `TenantSetupWizard.jsx:409-428`
**Fix:** Include error reason in toast

### ERR-017 [P4]: mapSupabaseErrorToToast only handles one constraint
**File:** `utils/mapSupabaseErrorToToast.js:5-23`
**Fix:** Add mappings for 23505 (duplicate key) for tenant slug, package key

### ERR-018 [P4]: getFriendlyMessage lacks platform-specific errors
**File:** `utils/errors.js:5-94`
**Fix:** Add tenant slug conflict, package key conflict, platform role errors

### ERR-019 [P4]: retryWithBackoff doesn't retry on 429
**File:** `utils/retryWithBackoff.js:24-31`
**Fix:** Add `if (error.status === 429) return true;`

### ERR-020 [P4]: Circuit breaker defined but unused
**File:** `utils/circuitBreaker.js:94-96`
**Fix:** Use `rpcBreaker.execute()` for critical RPC calls

---

## Audit 5: Form Validation — 20 Findings

### FORM-001 [P2]: Weak email regex in TenantSetupWizard
**File:** `TenantSetupWizard.jsx:43-45`
**Fix:** Import `isValidEmail` from `validators.js`

### FORM-002 [P2]: Slug validation lacks max length
**File:** `TenantSetupWizard.jsx:363`
**Fix:** `if (form.slug.length > 50) nextErrors.slug = 'Slug must be 2-50 characters.';`

### FORM-003 [P2]: Domain validation not using centralized validator
**File:** `TenantSetupWizard.jsx:364`
**Fix:** Use `isValidUrl(form.domain, ['https'])`

### FORM-004 [P2]: Logo URL field has no validation
**File:** `TenantSetupWizard.jsx:124-129`
**Fix:** Add URL validation

### FORM-005 [P2]: Owner email allows empty submission
**File:** `TenantSetupWizard.jsx:370`
**Fix:** Make required if field is shown

### FORM-006 [P2]: Owner name fields lack length constraints
**File:** `TenantSetupWizard.jsx:248-261`
**Fix:** Add max 50 character validation

### FORM-007 [P3]: Input component lacks aria-invalid/aria-describedby
**File:** `TenantSetupWizard.jsx:47-62`
**Fix:** Add accessibility attributes

### FORM-008 [P3]: No sanitization on URL fields
**File:** `TenantSetupWizard.jsx:52-58`
**Fix:** Use DOMPurify for URL fields

### FORM-009 [P2]: PackageEditorModal lacks length validation
**File:** `PackageEditorModal.jsx:67-77`
**Fix:** Add max length on display_name (100) and description (500)

### FORM-010 [P2]: Tier order allows negative numbers
**File:** `PackageEditorModal.jsx:74`
**Fix:** `if (Number(form.tier_order) < 0) nextErrors.tier_order = ...`

### FORM-011 [P2]: Price fields lack server-side validation
**File:** `PackageEditorModal.jsx:259-280`
**Fix:** Add negative price validation in validate()

### FORM-012 [P3]: PackageEditorModal inputs lack aria attributes
**File:** `PackageEditorModal.jsx:166-186`
**Fix:** Add aria-invalid, aria-describedby

### FORM-013 [P3]: No XSS sanitization on package form
**File:** `PackageEditorModal.jsx:118-125`
**Fix:** Use DOMPurify.sanitize on text fields

### FORM-014 [P2]: PlatformUsersPage email validation only checks '@'
**File:** `PlatformUsersPage.jsx:97-100`
**Fix:** Use `isValidEmail` from validators.js

### FORM-015 [P2]: Add tenant form doesn't validate role selection
**File:** `PlatformUsersPage.jsx:141-144`
**Fix:** Require role selection

### FORM-016-019 [P3]: No inline error display in PlatformUsersPage
**File:** `PlatformUsersPage.jsx:213-319`
**Fix:** Add error state and inline error messages

### FORM-020 [P4]: No input sanitization in PlatformUsersPage
**Fix:** Add DOMPurify sanitization
