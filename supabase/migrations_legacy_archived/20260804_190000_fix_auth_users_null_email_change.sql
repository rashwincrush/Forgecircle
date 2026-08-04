-- Fix: NULL email_change column in auth.users causing 500 errors on login
-- Root cause: am@forgecircle.test and csm@forgecircle.test had email_change = NULL
-- while working accounts had email_change = '' (empty string)
-- GoTrue auth service cannot scan NULL into string field
-- Error: "sql: Scan error on column index 8, name email_change: converting NULL to string is unsupported"
-- Applied via FoundersOS MCP apply_migration on 2026-08-04

UPDATE auth.users SET email_change = '' WHERE email_change IS NULL;
