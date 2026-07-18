BEGIN;

INSERT INTO public.tenants (id, name, slug) 
VALUES ('00000000-0000-0000-0000-000000000002', 'Test Tenant B', 'test-tenant-b')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.profiles (id, email, role, tenant_id, first_name, last_name, is_approved, approval_status, verified, is_deleted, degree_program, graduation_year) VALUES
  ('a0000000-0000-0000-0000-000000000001', 'gate2.student.b@test-tenant-b.local', 'student', '00000000-0000-0000-0000-000000000002', 'Gate2', 'StudentB', true, 'approved', true, false, 'BTECH', 2025),
  ('a0000000-0000-0000-0000-000000000002', 'gate2.admin.b@test-tenant-b.local', 'admin', '00000000-0000-0000-0000-000000000002', 'Gate2', 'AdminB', true, 'approved', true, false, NULL, NULL),
  ('a0000000-0000-0000-0000-000000000003', 'gate2.alumni.b@test-tenant-b.local', 'alumni', '00000000-0000-0000-0000-000000000002', 'Gate2', 'AlumniB', true, 'approved', true, false, 'BTECH', 2020),
  ('a0000000-0000-0000-0000-000000000004', 'gate2.employer.b@test-tenant-b.local', 'employer', '00000000-0000-0000-0000-000000000002', 'Gate2', 'EmployerB', true, 'approved', true, false, NULL, NULL),
  ('a0000000-0000-0000-0000-000000000005', 'gate2.superadmin.b@test-tenant-b.local', 'super_admin', '00000000-0000-0000-0000-000000000002', 'Gate2', 'SuperAdminB', true, 'approved', true, false, NULL, NULL)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_active, is_default) VALUES
  ('00000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 'member', true, true),
  ('00000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000002', 'admin', true, true),
  ('00000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000003', 'member', true, true),
  ('00000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000004', 'member', true, true),
  ('00000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000005', 'super_admin', true, true)
ON CONFLICT (tenant_id, user_id) DO NOTHING;

INSERT INTO public.feature_flags (key, enabled) VALUES
  ('multi_tenant_enabled', true)
ON CONFLICT (key) DO UPDATE SET enabled = true;

COMMIT;
