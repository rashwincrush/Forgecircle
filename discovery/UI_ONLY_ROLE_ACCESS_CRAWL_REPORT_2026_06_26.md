# UI-Only Role Access Crawl Report

**Date:** 2026-06-26  
**Base URL:** http://localhost:3000  
**Method:** Playwright browser automation, no DB/MCP/Supabase commands. No screenshots saved.

## Summary

- Roles tested: 8
- Routes tested: 84
- Passed: 81
- Failed: 3

## Results

| role | route | expected | actual | pass/fail | final_url | body_snippet | console_errors | network_errors |
|------|-------|----------|--------|-----------|-----------|----------------|----------------|----------------|
| Super Admin | /dashboard | dashboard | dashboard | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 12 | 0 |
| Super Admin | /admin/users | allowed | allowed | pass | http://localhost:3000/admin/users |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Super Admin | /admin/settings | allowed | allowed | pass | http://localhost:3000/admin/settings |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Super Admin | /admin/super-admin | allowed | allowed | pass | http://localhost:3000/admin/super-admin |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Super Admin | /admin/support | allowed | blocked | fail | http://localhost:3000/admin/support |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Super Admin | /admin/placement-drives | allowed | allowed | pass | http://localhost:3000/admin/placement-drives |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Super Admin | /admin/companies | allowed | allowed | pass | http://localhost:3000/admin/companies |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Super Admin | /directory | allowed | allowed | pass | http://localhost:3000/directory |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Super Admin | /jobs | allowed | allowed | pass | http://localhost:3000/jobs?page=1&sort=created_at%2Cdesc&view=grid |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Super Admin | /placement | allowed | allowed | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Super Admin | /mentorship | allowed | allowed | pass | http://localhost:3000/mentorship |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Super Admin | /groups | allowed | allowed | pass | http://localhost:3000/groups |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Super Admin | /messages | allowed | allowed | pass | http://localhost:3000/messages |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Super Admin | /notifications | allowed | allowed | pass | http://localhost:3000/notifications |  You need to enable JavaScript to run this app. Skip to main | 7 | 0 |
| Admin | /dashboard | dashboard | dashboard | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 14 | 4 |
| Admin | /admin/users | allowed | allowed | pass | http://localhost:3000/admin/users |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Admin | /admin/settings | allowed | allowed | pass | http://localhost:3000/admin/settings |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Admin | /admin/super-admin | blocked | blocked | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 3 | 2 |
| Admin | /admin/support | blocked | blocked | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 3 | 2 |
| Admin | /admin/placement-drives | allowed | allowed | pass | http://localhost:3000/admin/placement-drives |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Admin | /admin/companies | allowed | allowed | pass | http://localhost:3000/admin/companies |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Admin | /directory | allowed | allowed | pass | http://localhost:3000/directory |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Admin | /jobs | allowed | allowed | pass | http://localhost:3000/jobs?page=1&sort=created_at%2Cdesc&view=grid |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Admin | /placement | allowed | allowed | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 3 | 2 |
| Admin | /mentorship | allowed | allowed | pass | http://localhost:3000/mentorship |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Admin | /groups | allowed | allowed | pass | http://localhost:3000/groups |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Admin | /messages | allowed | allowed | pass | http://localhost:3000/messages |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Admin | /notifications | allowed | allowed | pass | http://localhost:3000/notifications |  You need to enable JavaScript to run this app. Skip to main | 7 | 0 |
| Placement Officer | /dashboard | dashboard | dashboard | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 10 | 0 |
| Placement Officer | /admin/placement-drives | allowed | allowed | pass | http://localhost:3000/admin/placement-drives |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Placement Officer | /admin/companies | allowed | allowed | pass | http://localhost:3000/admin/companies |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Placement Officer | /admin/users | blocked | blocked | pass | http://localhost:3000/admin/users |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Placement Officer | /admin/settings | blocked | blocked | pass | http://localhost:3000/admin/settings |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Placement Officer | /admin/super-admin | blocked | blocked | pass | http://localhost:3000/admin/super-admin |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Placement Officer | /directory | allowed | allowed | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Placement Officer | /jobs | allowed | allowed | pass | http://localhost:3000/jobs?page=1&sort=created_at%2Cdesc&view=grid |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Placement Officer | /placement | allowed | allowed | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Placement Officer | /mentorship | blocked | blocked | pass | http://localhost:3000/mentorship |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Placement Officer | /groups | allowed | allowed | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Placement Officer | /messages | allowed | allowed | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Placement Officer | /notifications | allowed | allowed | pass | http://localhost:3000/notifications |  You need to enable JavaScript to run this app. Skip to main | 3 | 0 |
| Alumni | /dashboard | dashboard | dashboard | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 10 | 0 |
| Alumni | /directory | allowed | allowed | pass | http://localhost:3000/directory |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Alumni | /jobs | allowed | allowed | pass | http://localhost:3000/jobs?page=1&sort=created_at%2Cdesc&view=grid |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Alumni | /jobs/post | allowed | allowed | pass | http://localhost:3000/jobs/post |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Alumni | /my-applications | allowed | allowed | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Alumni | /mentorship | allowed | blocked | fail | http://localhost:3000/mentorship |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Alumni | /groups | allowed | allowed | pass | http://localhost:3000/groups |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Alumni | /messages | allowed | allowed | pass | http://localhost:3000/messages |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Alumni | /notifications | allowed | allowed | pass | http://localhost:3000/notifications |  You need to enable JavaScript to run this app. Skip to main | 7 | 0 |
| Alumni | /alumni-giving | allowed | blocked | fail | http://localhost:3000/alumni-giving |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Alumni | /placement | allowed | allowed | pass | http://localhost:3000/placement/drives |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Alumni | /admin/users | blocked | blocked | pass | http://localhost:3000/admin/users |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Alumni | /admin/placement-drives | blocked | blocked | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Student | /dashboard | dashboard | dashboard | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 10 | 0 |
| Student | /directory | allowed | allowed | pass | http://localhost:3000/directory |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Student | /jobs | allowed | allowed | pass | http://localhost:3000/jobs?page=1&sort=created_at%2Cdesc&view=grid |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Student | /my-applications | allowed | allowed | pass | http://localhost:3000/my-applications |  You need to enable JavaScript to run this app. Skip to main | 2 | 0 |
| Student | /mentorship | allowed | allowed | pass | http://localhost:3000/mentorship |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Student | /groups | allowed | allowed | pass | http://localhost:3000/groups |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Student | /messages | allowed | allowed | pass | http://localhost:3000/messages |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Student | /notifications | allowed | allowed | pass | http://localhost:3000/notifications |  You need to enable JavaScript to run this app. Skip to main | 7 | 0 |
| Student | /placement | allowed | allowed | pass | http://localhost:3000/placement/drives |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Student | /placement/profile | allowed | allowed | pass | http://localhost:3000/placement/profile |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Student | /admin/users | blocked | blocked | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Student | /jobs/post | blocked | blocked | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Employer | /dashboard | dashboard | dashboard | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 10 | 0 |
| Employer | /jobs | allowed | allowed | pass | http://localhost:3000/jobs?page=1&sort=created_at%2Cdesc&view=grid |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Employer | /jobs/post | allowed | allowed | pass | http://localhost:3000/jobs/post |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Employer | /jobs/applications | allowed | allowed | pass | http://localhost:3000/jobs?page=1&sort=created_at%2Cdesc&view=grid |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Employer | /company/edit | allowed | allowed | pass | http://localhost:3000/company/edit |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Employer | /notifications | allowed | allowed | pass | http://localhost:3000/notifications |  You need to enable JavaScript to run this app. Skip to main | 3 | 0 |
| Employer | /directory | blocked | blocked | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Employer | /groups | blocked | blocked | pass | http://localhost:3000/groups |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Employer | /mentorship | blocked | blocked | pass | http://localhost:3000/mentorship |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Employer | /alumni-giving | blocked | blocked | pass | http://localhost:3000/dashboard |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Employer | /admin/users | blocked | blocked | pass | http://localhost:3000/admin/users |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Pending User | /dashboard | pending | pending | pass | http://localhost:3000/pending-approval |  You need to enable JavaScript to run this app. Skip to main | 10 | 0 |
| Pending User | /directory | pending | pending | pass | http://localhost:3000/pending-approval |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Pending User | /jobs | pending | pending | pass | http://localhost:3000/pending-approval |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Pending User | /profile | blocked | blocked | pass | http://localhost:3000/pending-approval |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Rejected User | /dashboard | rejected | rejected | pass | http://localhost:3000/rejection |  You need to enable JavaScript to run this app. Skip to main | 10 | 0 |
| Rejected User | /rejection | rejected | rejected | pass | http://localhost:3000/rejection |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |
| Rejected User | /profile | blocked | blocked | pass | http://localhost:3000/rejection |  You need to enable JavaScript to run this app. Skip to main | 1 | 0 |

## Console/Network Samples

### Super Admin / /dashboard
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks"]
### Super Admin / /admin/users
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Super Admin / /admin/settings
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Super Admin / /admin/super-admin
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Super Admin / /admin/support
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Super Admin / /admin/placement-drives
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Super Admin / /admin/companies
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Super Admin / /directory
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Super Admin / /jobs
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Super Admin / /placement
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Super Admin / /mentorship
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Super Admin / /groups
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Super Admin / /messages
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Super Admin / /notifications
- Console: ["The above error occurred in the <NotificationsPage> component:\n\n    at NotificationsPage (http://localhost:3000/static/js/bundle.js:123115:69)\n    at ErrorBoundary (http://localhost:3000/static/js/bun","ErrorBoundary caught error: tried to subscribe multiple times. 'subscribe' can only be called a single time per channel instance {componentStack: \n    at NotificationsPage (http://localhost:3000/s…tp:","The above error occurred in the <NotificationsPage> component:\n\n    at NotificationsPage (http://localhost:3000/static/js/bundle.js:123115:69)\n    at ErrorBoundary (http://localhost:3000/static/js/bun"]
### Admin / /dashboard
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks"]
- Network: ["GET https://sjksibkuxvduuuvakwqx.supabase.co/rest/v1/dashboard_preferences?select=layout_json&user_id=eq.8072df2b-6d7e-4b36- -> 406","GET https://sjksibkuxvduuuvakwqx.supabase.co/rest/v1/dashboard_preferences?select=layout_json&user_id=eq.8072df2b-6d7e-4b36- -> 406","GET https://sjksibkuxvduuuvakwqx.supabase.co/rest/v1/dashboard_preferences?select=layout_json&user_id=eq.8072df2b-6d7e-4b36- -> 406"]
### Admin / /admin/users
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Admin / /admin/settings
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Admin / /admin/super-admin
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","Failed to load resource: the server responded with a status of 406 ()","Failed to load resource: the server responded with a status of 406 ()"]
- Network: ["GET https://sjksibkuxvduuuvakwqx.supabase.co/rest/v1/dashboard_preferences?select=layout_json&user_id=eq.8072df2b-6d7e-4b36- -> 406","GET https://sjksibkuxvduuuvakwqx.supabase.co/rest/v1/dashboard_preferences?select=layout_json&user_id=eq.8072df2b-6d7e-4b36- -> 406"]
### Admin / /admin/support
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","Failed to load resource: the server responded with a status of 406 ()","Failed to load resource: the server responded with a status of 406 ()"]
- Network: ["GET https://sjksibkuxvduuuvakwqx.supabase.co/rest/v1/dashboard_preferences?select=layout_json&user_id=eq.8072df2b-6d7e-4b36- -> 406","GET https://sjksibkuxvduuuvakwqx.supabase.co/rest/v1/dashboard_preferences?select=layout_json&user_id=eq.8072df2b-6d7e-4b36- -> 406"]
### Admin / /admin/placement-drives
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Admin / /admin/companies
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Admin / /directory
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Admin / /jobs
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Admin / /placement
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","Failed to load resource: the server responded with a status of 406 ()","Failed to load resource: the server responded with a status of 406 ()"]
- Network: ["GET https://sjksibkuxvduuuvakwqx.supabase.co/rest/v1/dashboard_preferences?select=layout_json&user_id=eq.8072df2b-6d7e-4b36- -> 406","GET https://sjksibkuxvduuuvakwqx.supabase.co/rest/v1/dashboard_preferences?select=layout_json&user_id=eq.8072df2b-6d7e-4b36- -> 406"]
### Admin / /mentorship
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Admin / /groups
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Admin / /messages
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Admin / /notifications
- Console: ["The above error occurred in the <NotificationsPage> component:\n\n    at NotificationsPage (http://localhost:3000/static/js/bundle.js:123115:69)\n    at ErrorBoundary (http://localhost:3000/static/js/bun","ErrorBoundary caught error: tried to subscribe multiple times. 'subscribe' can only be called a single time per channel instance {componentStack: \n    at NotificationsPage (http://localhost:3000/s…tp:","The above error occurred in the <NotificationsPage> component:\n\n    at NotificationsPage (http://localhost:3000/static/js/bundle.js:123115:69)\n    at ErrorBoundary (http://localhost:3000/static/js/bun"]
### Placement Officer / /dashboard
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks"]
### Placement Officer / /admin/placement-drives
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Placement Officer / /admin/companies
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Placement Officer / /admin/users
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Placement Officer / /admin/settings
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Placement Officer / /admin/super-admin
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Placement Officer / /directory
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Placement Officer / /jobs
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Placement Officer / /placement
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Placement Officer / /mentorship
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Placement Officer / /groups
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Placement Officer / /messages
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Placement Officer / /notifications
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","Error fetching connection requests: {code: PGRST201, details: Array(2), hint: Try changing 'requester_id' to one of the followin…nd the desired relationship in the 'details' key., message: Could not e","Error fetching connection requests: {code: PGRST201, details: Array(2), hint: Try changing 'requester_id' to one of the followin…nd the desired relationship in the 'details' key., message: Could not e"]
### Alumni / /dashboard
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks"]
### Alumni / /directory
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Alumni / /jobs
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Alumni / /jobs/post
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Alumni / /my-applications
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Alumni / /mentorship
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Alumni / /groups
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Alumni / /messages
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Alumni / /notifications
- Console: ["The above error occurred in the <NotificationsPage> component:\n\n    at NotificationsPage (http://localhost:3000/static/js/bundle.js:123115:69)\n    at ErrorBoundary (http://localhost:3000/static/js/bun","ErrorBoundary caught error: tried to subscribe multiple times. 'subscribe' can only be called a single time per channel instance {componentStack: \n    at NotificationsPage (http://localhost:3000/s…tp:","The above error occurred in the <NotificationsPage> component:\n\n    at NotificationsPage (http://localhost:3000/static/js/bundle.js:123115:69)\n    at ErrorBoundary (http://localhost:3000/static/js/bun"]
### Alumni / /alumni-giving
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Alumni / /placement
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Alumni / /admin/users
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Alumni / /admin/placement-drives
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Student / /dashboard
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks"]
### Student / /directory
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Student / /jobs
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Student / /my-applications
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","Warning: Failed %s type: %s%s prop The prop `offer` is marked as required in `OfferLetterView`, but its value is `null`. \n    at OfferLetterView (http://localhost:3000/static/js/bundle.js:99386:3)\n   "]
### Student / /mentorship
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Student / /groups
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Student / /messages
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Student / /notifications
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","The above error occurred in the <NotificationsPage> component:\n\n    at NotificationsPage (http://localhost:3000/static/js/bundle.js:123115:69)\n    at ErrorBoundary (http://localhost:3000/static/js/bun","ErrorBoundary caught error: tried to subscribe multiple times. 'subscribe' can only be called a single time per channel instance {componentStack: \n    at NotificationsPage (http://localhost:3000/s…tp:"]
### Student / /placement
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Student / /placement/profile
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Student / /admin/users
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Student / /jobs/post
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Employer / /dashboard
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks"]
### Employer / /jobs
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Employer / /jobs/post
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Employer / /jobs/applications
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Employer / /company/edit
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Employer / /notifications
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","Error fetching connection requests: {code: PGRST201, details: Array(2), hint: Try changing 'requester_id' to one of the followin…nd the desired relationship in the 'details' key., message: Could not e","Error fetching connection requests: {code: PGRST201, details: Array(2), hint: Try changing 'requester_id' to one of the followin…nd the desired relationship in the 'details' key., message: Could not e"]
### Employer / /directory
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Employer / /groups
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Employer / /mentorship
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Employer / /alumni-giving
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Employer / /admin/users
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Pending User / /dashboard
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks"]
### Pending User / /directory
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Pending User / /jobs
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Pending User / /profile
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Rejected User / /dashboard
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks","Fix any of the following:\n  Some page content is not contained by landmarks"]
### Rejected User / /rejection
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
### Rejected User / /profile
- Console: ["Fix any of the following:\n  Some page content is not contained by landmarks"]
