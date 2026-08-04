-- Fix: Reset passwords for 3 test accounts that had wrong passwords
-- Accounts: am@forgecircle.test, csm@forgecircle.test, platform-owner@forgecircle.test
-- Password reset to canonical test password: ForgeP1lot2026!
-- Applied via FoundersOS MCP apply_migration on 2026-08-04

UPDATE auth.users
SET encrypted_password = crypt('ForgeP1lot2026!', gen_salt('bf', 10))
WHERE email IN ('am@forgecircle.test', 'csm@forgecircle.test', 'platform-owner@forgecircle.test');
