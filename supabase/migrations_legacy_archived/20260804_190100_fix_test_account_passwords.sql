-- Fix: Reset passwords for 3 test accounts that had wrong passwords
-- Accounts: am@forgecircle.test, csm@forgecircle.test, platform-owner@forgecircle.test
-- SECURITY P0 (2026-08-06 forensic): Password redacted from git history.
--   The original password was visible in this file and is compromised.
--   ACTION REQUIRED (Ashwin): Rotate these 3 test account passwords on the live DB
--   immediately. Do NOT reuse the redacted value. Use a new strong password.
-- Applied via FoundersOS MCP apply_migration on 2026-08-04

UPDATE auth.users
SET encrypted_password = crypt('<REDACTED-ROTATE-ME>', gen_salt('bf', 10))
WHERE email IN ('am@forgecircle.test', 'csm@forgecircle.test', 'platform-owner@forgecircle.test');
