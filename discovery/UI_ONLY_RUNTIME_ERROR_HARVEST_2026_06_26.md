# UI-Only Runtime Error Harvest

**Date:** 2026-06-26  
**Sources:** UI role access crawl + module lifecycle smoke sweep + `whole-app-ui-flow-and-error-harvest.spec.ts` console/network audit.

## Summary

- Total error rows: 131
- Unique modules with errors: 14
- P1: 23
- P2: 108

## Error Groups

| module | role | route | error_type | severity | owner_area | known_from_prior |
|--------|------|-------|------------|----------|------------|------------------|
| Dashboard | Super Admin | /dashboard | a11y_warning | P2 | UIUX | no |
| Dashboard | Super Admin | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Super Admin | /dashboard | a11y_warning | P2 | UIUX | yes |
| Admin | Super Admin | /admin/users | a11y_warning | P2 | UIUX | yes |
| Admin | Super Admin | /admin/settings | a11y_warning | P2 | UIUX | yes |
| Admin | Super Admin | /admin/super-admin | a11y_warning | P2 | UIUX | yes |
| Admin | Super Admin | /admin/support | a11y_warning | P2 | UIUX | yes |
| Admin | Super Admin | /admin/placement-drives | a11y_warning | P2 | UIUX | yes |
| Admin | Super Admin | /admin/companies | a11y_warning | P2 | UIUX | yes |
| Directory | Super Admin | /directory | a11y_warning | P2 | UIUX | yes |
| Jobs | Super Admin | /jobs | a11y_warning | P2 | UIUX | yes |
| Placement | Super Admin | /placement | a11y_warning | P2 | UIUX | yes |
| Mentorship | Super Admin | /mentorship | a11y_warning | P2 | UIUX | yes |
| Groups | Super Admin | /groups | a11y_warning | P2 | UIUX | yes |
| Messaging | Super Admin | /messages | a11y_warning | P2 | UIUX | yes |
| Notifications | Super Admin | /notifications | react_runtime_error | P1 | Notifications | yes |
| Notifications | Super Admin | /notifications | react_runtime_error | P1 | Notifications | yes |
| Notifications | Super Admin | /notifications | react_runtime_error | P1 | Notifications | yes |
| Dashboard | Admin | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Admin | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Admin | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Admin | /dashboard | api_406 | P1 | Dashboard | yes |
| Dashboard | Admin | /dashboard | api_406 | P1 | Dashboard | yes |
| Dashboard | Admin | /dashboard | api_406 | P1 | Dashboard | yes |
| Admin | Admin | /admin/users | a11y_warning | P2 | UIUX | yes |
| Admin | Admin | /admin/settings | a11y_warning | P2 | UIUX | yes |
| Admin | Admin | /admin/super-admin | a11y_warning | P2 | UIUX | yes |
| Admin | Admin | /admin/super-admin | console_error | P2 | Frontend | no |
| Admin | Admin | /admin/super-admin | console_error | P2 | Frontend | no |
| Admin | Admin | /admin/super-admin | api_406 | P1 | Dashboard | yes |
| Admin | Admin | /admin/super-admin | api_406 | P1 | Dashboard | yes |
| Admin | Admin | /admin/support | a11y_warning | P2 | UIUX | yes |
| Admin | Admin | /admin/support | console_error | P2 | Frontend | no |
| Admin | Admin | /admin/support | console_error | P2 | Frontend | no |
| Admin | Admin | /admin/support | api_406 | P1 | Dashboard | yes |
| Admin | Admin | /admin/support | api_406 | P1 | Dashboard | yes |
| Admin | Admin | /admin/placement-drives | a11y_warning | P2 | UIUX | yes |
| Admin | Admin | /admin/companies | a11y_warning | P2 | UIUX | yes |
| Directory | Admin | /directory | a11y_warning | P2 | UIUX | yes |
| Jobs | Admin | /jobs | a11y_warning | P2 | UIUX | yes |
| Placement | Admin | /placement | a11y_warning | P2 | UIUX | yes |
| Placement | Admin | /placement | console_error | P2 | Frontend | no |
| Placement | Admin | /placement | console_error | P2 | Frontend | no |
| Placement | Admin | /placement | api_406 | P1 | Dashboard | yes |
| Placement | Admin | /placement | api_406 | P1 | Dashboard | yes |
| Mentorship | Admin | /mentorship | a11y_warning | P2 | UIUX | yes |
| Groups | Admin | /groups | a11y_warning | P2 | UIUX | yes |
| Messaging | Admin | /messages | a11y_warning | P2 | UIUX | yes |
| Notifications | Admin | /notifications | react_runtime_error | P1 | Notifications | yes |
| Notifications | Admin | /notifications | react_runtime_error | P1 | Notifications | yes |
| Notifications | Admin | /notifications | react_runtime_error | P1 | Notifications | yes |
| Dashboard | Placement Officer | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Placement Officer | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Placement Officer | /dashboard | a11y_warning | P2 | UIUX | yes |
| Admin | Placement Officer | /admin/placement-drives | a11y_warning | P2 | UIUX | yes |
| Admin | Placement Officer | /admin/companies | a11y_warning | P2 | UIUX | yes |
| Admin | Placement Officer | /admin/users | a11y_warning | P2 | UIUX | yes |
| Admin | Placement Officer | /admin/settings | a11y_warning | P2 | UIUX | yes |
| Admin | Placement Officer | /admin/super-admin | a11y_warning | P2 | UIUX | yes |
| Directory | Placement Officer | /directory | a11y_warning | P2 | UIUX | yes |
| Jobs | Placement Officer | /jobs | a11y_warning | P2 | UIUX | yes |
| Placement | Placement Officer | /placement | a11y_warning | P2 | UIUX | yes |
| Mentorship | Placement Officer | /mentorship | a11y_warning | P2 | UIUX | yes |
| Groups | Placement Officer | /groups | a11y_warning | P2 | UIUX | yes |
| Messaging | Placement Officer | /messages | a11y_warning | P2 | UIUX | yes |
| Notifications | Placement Officer | /notifications | a11y_warning | P2 | UIUX | yes |
| Notifications | Placement Officer | /notifications | console_error | P2 | Frontend | no |
| Notifications | Placement Officer | /notifications | console_error | P2 | Frontend | no |
| Dashboard | Alumni | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Alumni | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Alumni | /dashboard | a11y_warning | P2 | UIUX | yes |
| Directory | Alumni | /directory | a11y_warning | P2 | UIUX | yes |
| Jobs | Alumni | /jobs | a11y_warning | P2 | UIUX | yes |
| Jobs | Alumni | /jobs/post | a11y_warning | P2 | UIUX | yes |
| Core | Alumni | /my-applications | a11y_warning | P2 | UIUX | yes |
| Mentorship | Alumni | /mentorship | a11y_warning | P2 | UIUX | yes |
| Groups | Alumni | /groups | a11y_warning | P2 | UIUX | yes |
| Messaging | Alumni | /messages | a11y_warning | P2 | UIUX | yes |
| Notifications | Alumni | /notifications | react_runtime_error | P1 | Notifications | yes |
| Notifications | Alumni | /notifications | react_runtime_error | P1 | Notifications | yes |
| Notifications | Alumni | /notifications | react_runtime_error | P1 | Notifications | yes |
| Giving | Alumni | /alumni-giving | a11y_warning | P2 | UIUX | yes |
| Placement | Alumni | /placement | a11y_warning | P2 | UIUX | yes |
| Admin | Alumni | /admin/users | a11y_warning | P2 | UIUX | yes |
| Admin | Alumni | /admin/placement-drives | a11y_warning | P2 | UIUX | yes |
| Dashboard | Student | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Student | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Student | /dashboard | a11y_warning | P2 | UIUX | yes |
| Directory | Student | /directory | a11y_warning | P2 | UIUX | yes |
| Jobs | Student | /jobs | a11y_warning | P2 | UIUX | yes |
| Core | Student | /my-applications | a11y_warning | P2 | UIUX | yes |
| Core | Student | /my-applications | console_error | P2 | Frontend | no |
| Mentorship | Student | /mentorship | a11y_warning | P2 | UIUX | yes |
| Groups | Student | /groups | a11y_warning | P2 | UIUX | yes |
| Messaging | Student | /messages | a11y_warning | P2 | UIUX | yes |
| Notifications | Student | /notifications | a11y_warning | P2 | UIUX | yes |
| Notifications | Student | /notifications | react_runtime_error | P1 | Notifications | yes |
| Notifications | Student | /notifications | react_runtime_error | P1 | Notifications | yes |
| Placement | Student | /placement | a11y_warning | P2 | UIUX | yes |
| Profile | Student | /placement/profile | a11y_warning | P2 | UIUX | yes |
| Admin | Student | /admin/users | a11y_warning | P2 | UIUX | yes |
| Jobs | Student | /jobs/post | a11y_warning | P2 | UIUX | yes |
| Dashboard | Employer | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Employer | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Employer | /dashboard | a11y_warning | P2 | UIUX | yes |
| Jobs | Employer | /jobs | a11y_warning | P2 | UIUX | yes |
| Jobs | Employer | /jobs/post | a11y_warning | P2 | UIUX | yes |
| Jobs | Employer | /jobs/applications | a11y_warning | P2 | UIUX | yes |
| Company | Employer | /company/edit | a11y_warning | P2 | UIUX | yes |
| Notifications | Employer | /notifications | a11y_warning | P2 | UIUX | yes |
| Notifications | Employer | /notifications | console_error | P2 | Frontend | no |
| Notifications | Employer | /notifications | console_error | P2 | Frontend | no |
| Directory | Employer | /directory | a11y_warning | P2 | UIUX | yes |
| Groups | Employer | /groups | a11y_warning | P2 | UIUX | yes |
| Mentorship | Employer | /mentorship | a11y_warning | P2 | UIUX | yes |
| Giving | Employer | /alumni-giving | a11y_warning | P2 | UIUX | yes |
| Admin | Employer | /admin/users | a11y_warning | P2 | UIUX | yes |
| Dashboard | Pending User | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Pending User | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Pending User | /dashboard | a11y_warning | P2 | UIUX | yes |
| Directory | Pending User | /directory | a11y_warning | P2 | UIUX | yes |
| Jobs | Pending User | /jobs | a11y_warning | P2 | UIUX | yes |
| Profile | Pending User | /profile | a11y_warning | P2 | UIUX | yes |
| Dashboard | Rejected User | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Rejected User | /dashboard | a11y_warning | P2 | UIUX | yes |
| Dashboard | Rejected User | /dashboard | a11y_warning | P2 | UIUX | yes |
| Auth | Rejected User | /rejection | a11y_warning | P2 | UIUX | yes |
| Profile | Rejected User | /profile | a11y_warning | P2 | UIUX | yes |
| Dashboard | admin | /dashboard | api_406 | P1 | Dashboard/Backend | yes |
| Admin | admin | /admin/analytics | api_500 | P1 | Admin/Analytics | yes |
| Placement | student | /placement/drives | ui_test_failure | P1 | Placement | no |
