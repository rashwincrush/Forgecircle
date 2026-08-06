-- Canonical public schema seed data (catalogs, tenant)
-- Generated from pg_dump --data-only --inserts of the local canonical public schema on 2026-07-28

--
-- PostgreSQL database dump
--


-- Dumped from database version 17.6
-- Dumped by pg_dump version 18.1

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Data for Name: permission_catalog; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.permission_catalog VALUES ('cee6e8b2-872a-4d05-91bc-3265265503e6', 'platform.tenants.manage', 'Manage Tenants', 'Create, suspend, terminate tenants', true, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('0d600b0b-9179-4ae3-8b3e-a05bbb698a11', 'platform.users.invite', 'Invite Users', 'Invite users to platform', true, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('5265cb71-0e0c-4f7e-a3b7-82efe0561b54', 'platform.entitlements.manage', 'Manage Entitlements', 'Manage tenant packages and entitlements', true, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('a2310b29-5433-4150-a878-1e321cf359fd', 'platform.packages.manage', 'Manage Packages', 'Create and modify package definitions', true, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('347c91a8-2a63-4a6e-9bdd-f7f62257d0a1', 'platform.email.send', 'Send Emails', 'Send platform-level emails', true, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('d994941a-b7d6-4ab7-9447-8636ae765420', 'platform.email.send_templated', 'Send Templated Emails', 'Send templated emails via SMTP', true, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('e5d13d99-6092-40b4-9338-e49d31c3faba', 'platform.smtp.configure', 'Configure SMTP', 'Configure SMTP settings', true, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('55d34d6e-993c-48e2-bee3-40e88031c3c8', 'platform.storage.backup', 'Storage Backup', 'Manage storage backups', true, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('528aff06-d4c4-4b26-984d-0c7cec032f75', 'platform.security.alert', 'Security Alerts', 'Receive and manage security alerts', true, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('80c1974e-64b3-4ede-bd9e-46f53cb55067', 'platform.support.access', 'Support Access', 'Access support tickets and sessions', true, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('845de5fd-82e2-4521-8a26-d9124681ea9a', 'platform.roleplay.swap', 'Roleplay Swap', 'Impersonate users for debugging', true, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('b7a49f44-26d8-4be1-9644-4d9aafb3f24e', 'admin.console.access', 'Admin Console Access', 'Access tenant admin console', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('752ad471-f44c-42d4-bb1c-6905793edc23', 'admin.console.manage_settings', 'Manage Console Settings', 'Manage tenant admin console settings', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('04f2b6e6-854a-4dac-8e43-81436b2130ab', 'alumni_giving.access', 'Alumni Giving Access', 'Access alumni giving features', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('b574d7c9-86f0-48f2-a3eb-982ef121c593', 'company.crm.manage', 'Company CRM Manage', 'Manage company CRM records', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('4266777d-b5de-4118-ab97-d2d7976108f1', 'company.profile.manage', 'Company Profile Manage', 'Manage company profile', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('7d1d61de-1b55-4b2d-8012-ff6bdf59a064', 'directory.alumni.view', 'Directory Alumni View', 'View alumni directory', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('2312e705-c44f-4e29-a12c-156913bdcf5b', 'events.access', 'Events Access', 'Access events module', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('f8ecb78c-414d-4c7a-84b4-76957accdbaf', 'events.create', 'Events Create', 'Create events', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('d6c01e9a-2463-4725-99aa-46370b5a5744', 'groups.access', 'Groups Access', 'Access groups module', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('b25b67f5-8e20-4ceb-b46a-3bbe6a02875d', 'job_applications.view', 'Job Applications View', 'View job applications', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('580dcb41-939e-4ae4-b56b-c0f2623ead9b', 'jobs.apply', 'Jobs Apply', 'Apply for jobs', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('54f85f62-ea07-49d1-a6f6-a8a61351bbf5', 'jobs.manage', 'Jobs Manage', 'Manage all jobs in tenant', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('bd16216d-9566-40d8-881c-a4d4549b3435', 'jobs.post', 'Jobs Post', 'Post new jobs', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('7863e306-9363-433f-a652-bb785a31da7a', 'jobs.view', 'Jobs View', 'View jobs', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('d3f1dfa3-726e-43ab-8335-fa03d4e8c3b9', 'mentorship.manage', 'Mentorship Manage', 'Manage mentorship programs', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('2baeb1f0-ea20-49e7-a587-c2a07dbc4d69', 'mentorship.request', 'Mentorship Request', 'Request a mentor', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('b3b3f45c-f2a3-4258-8701-278a8ae6c213', 'messaging.send', 'Messaging Send', 'Send messages', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('96eb809f-b577-488e-9395-e2995de19452', 'news.access', 'News Access', 'Access news module', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('faeb7fb0-6e31-42c6-acef-524568283998', 'notifications.access', 'Notifications Access', 'Access notifications', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('6a6c96a3-4742-40a1-9310-d92bd4a611b8', 'placement_drives.manage', 'Placement Drives Manage', 'Manage placement drives', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('23182227-c89e-411d-9e7a-484f01e8a491', 'placement_reports.view', 'Placement Reports View', 'View placement reports', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('0e206088-5793-47a1-b8a2-3ad207456ee5', 'profile.settings.access', 'Profile Settings Access', 'Access profile settings', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('c783c472-e96d-467c-9f35-d148247f8855', 'tenant.content.moderate', 'Tenant Content Moderate', 'Moderate tenant content', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('433f42f1-a658-46df-b8ff-89c94173cecd', 'tenant.members.assign_admin', 'Assign Admin Role', 'Assign admin role to members', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('58cb1855-ab15-4f91-b0b1-1921a8c6d378', 'tenant.members.assign_institute_admin', 'Assign Tenant Admin', 'Assign institute_admin role', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('d5d8ea4e-f0bf-4878-9db9-394cc0fe7dd0', 'tenant.members.manage', 'Tenant Members Manage', 'Manage tenant memberships', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('b23861c4-9185-450e-9f0a-02d257af10fd', 'tenant.owner.assign', 'Tenant Owner Assign', 'Assign tenant owner', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('8c248626-de78-4ff5-80b1-e52da99f8de8', 'tenant.owner.transfer', 'Tenant Owner Transfer', 'Transfer tenant ownership', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('6817e828-27a8-415c-8599-452a82ea5b8d', 'tenant.placement.manage', 'Tenant Placement Manage', 'Manage tenant placement settings', false, '2026-07-28 16:40:15.26806+00');
INSERT INTO public.permission_catalog VALUES ('614ab566-450b-4c68-8704-4fb455142dee', 'tenant.settings.manage', 'Tenant Settings Manage', 'Manage tenant settings', false, '2026-07-28 16:40:15.26806+00');


--
-- Data for Name: role_catalog; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.role_catalog VALUES ('d6bc96cc-3d41-4bc9-9f5f-b130267887c4', 'platform_owner', 'Platform Owner', 'Full platform control including roleplay swap', 'platform', true, false, false, 100, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('1ea08cc1-2635-4f8d-867f-a5e33f929dd6', 'platform_admin', 'Platform Admin', 'Platform management except roleplay swap', 'platform', true, false, false, 90, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('582c2d74-5b36-47d6-8405-d5d94c447068', 'implementation_officer', 'Implementation Officer', 'Tenant onboarding and support access', 'platform', true, false, false, 80, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('6f0bd9b2-296b-4bf0-8040-6e82e11b35ac', 'institute_owner', 'Institute Owner', 'Full tenant ownership including transfer', 'tenant', false, true, false, 70, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('fddf189c-f607-4286-87be-47028abf7365', 'institute_admin', 'Institute Admin', 'Institute administration (replaces super_admin)', 'tenant', false, true, false, 60, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('0a0f1780-80b1-4313-b913-3cd00536296c', 'admin', 'Program Admin', 'Program-level admin with content and member management', 'tenant', false, true, false, 50, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('d907cea5-9a34-4378-b4b0-8c2ec2734caa', 'moderator', 'Moderator', 'Content moderation only', 'tenant', false, true, false, 40, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('0889dc23-f1ff-48f6-8bd2-7568b8fe3190', 'staff', 'Staff', 'Institute staff with limited admin', 'tenant', false, true, false, 35, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('8f0275f2-17b2-44da-8b09-7562ae70959c', 'placement_officer', 'Placement Officer', 'Manage placement drives and reports', 'tenant', false, true, false, 30, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('184aadfc-4df4-48d5-bc60-8068bf048547', 'faculty', 'Faculty', 'Faculty member', 'tenant', false, true, false, 25, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('e2004791-938d-4aa7-b484-e1cb3e9c4e4c', 'employer', 'Employer', 'Company representative who posts jobs', 'tenant', false, true, false, 20, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('aafb1fc9-0535-4265-b26c-b8229a1e7c73', 'recruiter', 'Recruiter', 'External recruiter', 'tenant', false, true, false, 15, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('66aeb895-71f7-430f-952e-9963b2a197f9', 'mentor', 'Mentor', 'Alumni mentor', 'tenant', false, true, false, 10, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('25f820d3-257b-4c2f-89a1-68d7f48059b0', 'alumni', 'Alumni', 'Alumni member', 'tenant', false, true, false, 5, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('6bf84dc4-c8aa-42b1-acc3-518117e1ec1f', 'student', 'Student', 'Current student', 'tenant', false, true, false, 5, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');
INSERT INTO public.role_catalog VALUES ('5e794beb-2dd7-4490-836e-8bc69d69466c', 'viewer', 'Viewer', 'Read-only access', 'tenant', false, true, false, 1, '2026-07-28 16:40:15.250247+00', '2026-07-28 16:40:15.250247+00');


--
-- Data for Name: role_permissions; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.role_permissions VALUES ('13523abb-6907-4e83-8587-bee2f1907bf1', 'd6bc96cc-3d41-4bc9-9f5f-b130267887c4', 'cee6e8b2-872a-4d05-91bc-3265265503e6', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('b995deea-f3a5-43f6-aa53-6edbc3386ec2', 'd6bc96cc-3d41-4bc9-9f5f-b130267887c4', '0d600b0b-9179-4ae3-8b3e-a05bbb698a11', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('e6788c57-cae1-4428-b2de-4d21f0129890', 'd6bc96cc-3d41-4bc9-9f5f-b130267887c4', '5265cb71-0e0c-4f7e-a3b7-82efe0561b54', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('c8101287-3d82-4351-9356-92d9c8765c75', 'd6bc96cc-3d41-4bc9-9f5f-b130267887c4', 'a2310b29-5433-4150-a878-1e321cf359fd', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('1d207852-f5d0-4bce-9937-97aca872fcb2', 'd6bc96cc-3d41-4bc9-9f5f-b130267887c4', '347c91a8-2a63-4a6e-9bdd-f7f62257d0a1', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('52e0b700-9fdf-40a0-a2eb-8484211317b1', 'd6bc96cc-3d41-4bc9-9f5f-b130267887c4', 'd994941a-b7d6-4ab7-9447-8636ae765420', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('058c53b7-72a5-458e-ba7b-8fb692735031', 'd6bc96cc-3d41-4bc9-9f5f-b130267887c4', 'e5d13d99-6092-40b4-9338-e49d31c3faba', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('ffe7e11b-6b51-432d-88bd-27d166d8a0c6', 'd6bc96cc-3d41-4bc9-9f5f-b130267887c4', '55d34d6e-993c-48e2-bee3-40e88031c3c8', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('f4b99720-a414-4455-81a2-ba6ecc2a71da', 'd6bc96cc-3d41-4bc9-9f5f-b130267887c4', '528aff06-d4c4-4b26-984d-0c7cec032f75', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('130f06a0-6956-46eb-bba3-5e987f4996c8', 'd6bc96cc-3d41-4bc9-9f5f-b130267887c4', '80c1974e-64b3-4ede-bd9e-46f53cb55067', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('da3abd9e-c089-4974-a6cd-e4572dc6d119', 'd6bc96cc-3d41-4bc9-9f5f-b130267887c4', '845de5fd-82e2-4521-8a26-d9124681ea9a', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('2598dbf6-2229-42df-a6f2-b99e06bdd892', '1ea08cc1-2635-4f8d-867f-a5e33f929dd6', 'cee6e8b2-872a-4d05-91bc-3265265503e6', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('e035d28f-e36a-44ff-b73f-ef06ec4abe3e', '1ea08cc1-2635-4f8d-867f-a5e33f929dd6', '0d600b0b-9179-4ae3-8b3e-a05bbb698a11', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('59f657a1-bae9-4614-93e8-1785104d93dd', '1ea08cc1-2635-4f8d-867f-a5e33f929dd6', '5265cb71-0e0c-4f7e-a3b7-82efe0561b54', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('3bab8394-99b7-44ce-be08-cf0fe5e0311b', '1ea08cc1-2635-4f8d-867f-a5e33f929dd6', 'a2310b29-5433-4150-a878-1e321cf359fd', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('f84b5d05-09b5-4045-ada8-1a3c965a65a2', '1ea08cc1-2635-4f8d-867f-a5e33f929dd6', '347c91a8-2a63-4a6e-9bdd-f7f62257d0a1', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('2466f531-0d14-428f-8728-30f2285b496b', '1ea08cc1-2635-4f8d-867f-a5e33f929dd6', 'd994941a-b7d6-4ab7-9447-8636ae765420', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('d8fa2115-a80c-4fa5-bbb2-d3d2df50f9f9', '1ea08cc1-2635-4f8d-867f-a5e33f929dd6', 'e5d13d99-6092-40b4-9338-e49d31c3faba', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('269a55c0-2a44-4b78-a7d2-ce437e1c4cd3', '1ea08cc1-2635-4f8d-867f-a5e33f929dd6', '55d34d6e-993c-48e2-bee3-40e88031c3c8', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('039428d6-53b9-4d5f-9ac7-f171d08e3f53', '1ea08cc1-2635-4f8d-867f-a5e33f929dd6', '528aff06-d4c4-4b26-984d-0c7cec032f75', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('2e9772f2-1382-4b7c-a67d-6ae0eb69d4e8', '1ea08cc1-2635-4f8d-867f-a5e33f929dd6', '80c1974e-64b3-4ede-bd9e-46f53cb55067', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('925ff1d4-2296-409a-901e-f107a5d10757', '582c2d74-5b36-47d6-8405-d5d94c447068', 'cee6e8b2-872a-4d05-91bc-3265265503e6', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('5375a649-52c3-44f4-903f-db11fd0c15b0', '582c2d74-5b36-47d6-8405-d5d94c447068', '80c1974e-64b3-4ede-bd9e-46f53cb55067', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('de07700e-45f1-478e-bbe3-8ce3819d1608', '6f0bd9b2-296b-4bf0-8040-6e82e11b35ac', 'c783c472-e96d-467c-9f35-d148247f8855', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('8519d917-8e16-4d34-bcf9-89c27b99e0cd', '6f0bd9b2-296b-4bf0-8040-6e82e11b35ac', '433f42f1-a658-46df-b8ff-89c94173cecd', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('c9931c99-1b17-4d98-898f-bab435abd26f', '6f0bd9b2-296b-4bf0-8040-6e82e11b35ac', '58cb1855-ab15-4f91-b0b1-1921a8c6d378', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('e49cfc9a-2947-4b72-86f5-4d336ad535aa', '6f0bd9b2-296b-4bf0-8040-6e82e11b35ac', 'd5d8ea4e-f0bf-4878-9db9-394cc0fe7dd0', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('727ca847-ced0-491b-bc3c-45855ce3852d', '6f0bd9b2-296b-4bf0-8040-6e82e11b35ac', 'b23861c4-9185-450e-9f0a-02d257af10fd', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('0e77a274-7ebb-48b0-963e-209f78fc9fd6', '6f0bd9b2-296b-4bf0-8040-6e82e11b35ac', '8c248626-de78-4ff5-80b1-e52da99f8de8', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('e615b5c5-eea9-48e2-a8ca-4a7a5a0ee07b', '6f0bd9b2-296b-4bf0-8040-6e82e11b35ac', '6817e828-27a8-415c-8599-452a82ea5b8d', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('f0aae87a-5e97-4c99-a862-c4173850ce78', '6f0bd9b2-296b-4bf0-8040-6e82e11b35ac', '614ab566-450b-4c68-8704-4fb455142dee', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('6e1832ef-97c8-4c15-839b-48a9da5eb9e0', 'fddf189c-f607-4286-87be-47028abf7365', 'b7a49f44-26d8-4be1-9644-4d9aafb3f24e', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('096d774f-9565-4dbd-b906-628e233cc655', 'fddf189c-f607-4286-87be-47028abf7365', '752ad471-f44c-42d4-bb1c-6905793edc23', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('f62eb34f-00b6-486c-8726-52da1cbe0f4e', 'fddf189c-f607-4286-87be-47028abf7365', '04f2b6e6-854a-4dac-8e43-81436b2130ab', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('88c39d99-d487-4065-b3dc-e7df398f656f', 'fddf189c-f607-4286-87be-47028abf7365', 'b574d7c9-86f0-48f2-a3eb-982ef121c593', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('0da5903d-c66f-4518-af0a-82699a603de2', 'fddf189c-f607-4286-87be-47028abf7365', '7d1d61de-1b55-4b2d-8012-ff6bdf59a064', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('787dd057-0cfc-47dc-9e2c-15f271fd2fb2', 'fddf189c-f607-4286-87be-47028abf7365', '2312e705-c44f-4e29-a12c-156913bdcf5b', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('ac7a762a-37bf-40c6-839e-6f1f2f739700', 'fddf189c-f607-4286-87be-47028abf7365', 'f8ecb78c-414d-4c7a-84b4-76957accdbaf', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('51dd0ddd-ff7f-436c-9178-9422b16ddb93', 'fddf189c-f607-4286-87be-47028abf7365', 'd6c01e9a-2463-4725-99aa-46370b5a5744', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('f59bd126-cd93-4790-88b9-f5e62ccca79c', 'fddf189c-f607-4286-87be-47028abf7365', 'bd16216d-9566-40d8-881c-a4d4549b3435', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('3f9bc6ac-ddcb-4ec2-b505-0923e8097d1d', 'fddf189c-f607-4286-87be-47028abf7365', '7863e306-9363-433f-a652-bb785a31da7a', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('2a78d3d0-fea9-4f0f-b234-b8e7f56fcece', 'fddf189c-f607-4286-87be-47028abf7365', 'd3f1dfa3-726e-43ab-8335-fa03d4e8c3b9', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('e2dfa217-8dca-4baf-8300-c9de51752254', 'fddf189c-f607-4286-87be-47028abf7365', 'b3b3f45c-f2a3-4258-8701-278a8ae6c213', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('fee47d2c-6e27-473a-a5b0-54725806dc32', 'fddf189c-f607-4286-87be-47028abf7365', '96eb809f-b577-488e-9395-e2995de19452', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('9cdbab5b-42d4-48f7-af90-162449ae5f40', 'fddf189c-f607-4286-87be-47028abf7365', 'faeb7fb0-6e31-42c6-acef-524568283998', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('2564f70f-51da-493c-a44b-b31a968ce6b0', 'fddf189c-f607-4286-87be-47028abf7365', '6a6c96a3-4742-40a1-9310-d92bd4a611b8', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('cbd7626c-9615-43ce-a308-256bf2850dc9', 'fddf189c-f607-4286-87be-47028abf7365', '23182227-c89e-411d-9e7a-484f01e8a491', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('47431a2f-66ce-4dd0-b67c-7f52c8b1ef1e', 'fddf189c-f607-4286-87be-47028abf7365', '0e206088-5793-47a1-b8a2-3ad207456ee5', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('1fc23f5d-3db6-45e0-8b02-1564c15d529a', 'fddf189c-f607-4286-87be-47028abf7365', 'c783c472-e96d-467c-9f35-d148247f8855', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('68e32ff6-27dc-4ef5-bcdb-2ec0c0cc22b9', 'fddf189c-f607-4286-87be-47028abf7365', '433f42f1-a658-46df-b8ff-89c94173cecd', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('eb91e8d5-d8e6-4e58-a0d9-e73caa2821be', 'fddf189c-f607-4286-87be-47028abf7365', 'd5d8ea4e-f0bf-4878-9db9-394cc0fe7dd0', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('0322387a-6c0b-4dfc-a9e0-14de877e0dac', 'fddf189c-f607-4286-87be-47028abf7365', '6817e828-27a8-415c-8599-452a82ea5b8d', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('16654831-5b38-4d49-998a-a0d8fa328af0', 'fddf189c-f607-4286-87be-47028abf7365', '614ab566-450b-4c68-8704-4fb455142dee', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('b14b2db2-bfee-4836-a68b-1736e6ccb2e2', '0a0f1780-80b1-4313-b913-3cd00536296c', 'b7a49f44-26d8-4be1-9644-4d9aafb3f24e', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('8fa40ea3-ee48-4528-904a-8ed9b2e12a37', '0a0f1780-80b1-4313-b913-3cd00536296c', '04f2b6e6-854a-4dac-8e43-81436b2130ab', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('c5e20f45-9bea-44cc-92e4-560de3f7f391', '0a0f1780-80b1-4313-b913-3cd00536296c', 'b574d7c9-86f0-48f2-a3eb-982ef121c593', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('239a9450-992a-41fa-86cd-ccee88ba5a8a', '0a0f1780-80b1-4313-b913-3cd00536296c', '7d1d61de-1b55-4b2d-8012-ff6bdf59a064', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('e2ca130d-dffe-4579-9577-6270d811d72b', '0a0f1780-80b1-4313-b913-3cd00536296c', '2312e705-c44f-4e29-a12c-156913bdcf5b', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('6618690d-315f-4de0-893a-c1b399273014', '0a0f1780-80b1-4313-b913-3cd00536296c', 'f8ecb78c-414d-4c7a-84b4-76957accdbaf', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('85c6261d-68f0-41d9-b6bc-f5ebe6d264e3', '0a0f1780-80b1-4313-b913-3cd00536296c', 'd6c01e9a-2463-4725-99aa-46370b5a5744', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('9c4e783b-2103-4012-8bd4-3f599059c64d', '0a0f1780-80b1-4313-b913-3cd00536296c', 'bd16216d-9566-40d8-881c-a4d4549b3435', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('dcb9f75a-6f24-4c4e-99f3-af6c3aeae2e3', '0a0f1780-80b1-4313-b913-3cd00536296c', '7863e306-9363-433f-a652-bb785a31da7a', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('9a208b1b-6980-4f84-bc0d-9cd214352e60', '0a0f1780-80b1-4313-b913-3cd00536296c', 'd3f1dfa3-726e-43ab-8335-fa03d4e8c3b9', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('45b6dd15-2099-425e-9c29-b78b7266e4de', '0a0f1780-80b1-4313-b913-3cd00536296c', 'b3b3f45c-f2a3-4258-8701-278a8ae6c213', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('11ee8373-39ed-45cd-8018-8a3aac8781b3', '0a0f1780-80b1-4313-b913-3cd00536296c', '96eb809f-b577-488e-9395-e2995de19452', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('9db03519-1d98-4395-8ba6-8f15a110b82e', '0a0f1780-80b1-4313-b913-3cd00536296c', 'faeb7fb0-6e31-42c6-acef-524568283998', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('dbd5ff90-8f0b-4212-82b2-50b58f4c57dd', '0a0f1780-80b1-4313-b913-3cd00536296c', '6a6c96a3-4742-40a1-9310-d92bd4a611b8', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('911c33b8-c76f-48c5-b65a-f9cec9ddc04d', '0a0f1780-80b1-4313-b913-3cd00536296c', '23182227-c89e-411d-9e7a-484f01e8a491', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('f395ec70-df42-4c51-9fe8-c449852c88ba', '0a0f1780-80b1-4313-b913-3cd00536296c', '0e206088-5793-47a1-b8a2-3ad207456ee5', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('cc868dcc-2d8c-4157-b919-e1d53f4f2f59', '0a0f1780-80b1-4313-b913-3cd00536296c', 'c783c472-e96d-467c-9f35-d148247f8855', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('ec6d6d49-6358-4c65-bbfe-3d23bb33a911', '0a0f1780-80b1-4313-b913-3cd00536296c', '6817e828-27a8-415c-8599-452a82ea5b8d', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('d23e5572-328b-4227-9507-095fe59f5b06', '8f0275f2-17b2-44da-8b09-7562ae70959c', 'b574d7c9-86f0-48f2-a3eb-982ef121c593', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('5c6100ed-bf25-45b5-8c22-b7d63a3f9ce3', '8f0275f2-17b2-44da-8b09-7562ae70959c', '2312e705-c44f-4e29-a12c-156913bdcf5b', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('905ea25d-3e93-4184-839e-3f128b31d919', '8f0275f2-17b2-44da-8b09-7562ae70959c', 'd6c01e9a-2463-4725-99aa-46370b5a5744', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('c025f6f9-a8b1-4b31-8f91-8df29e775bbe', '8f0275f2-17b2-44da-8b09-7562ae70959c', 'bd16216d-9566-40d8-881c-a4d4549b3435', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('47d2b8b3-38ea-499c-ba6f-7cede4ca1a6e', '8f0275f2-17b2-44da-8b09-7562ae70959c', 'b3b3f45c-f2a3-4258-8701-278a8ae6c213', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('6b3a9ed3-30ce-43d8-a6c4-4a880db1c94b', '8f0275f2-17b2-44da-8b09-7562ae70959c', '96eb809f-b577-488e-9395-e2995de19452', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('286c30a2-f3f6-4146-8682-3d9f3b2a6259', '8f0275f2-17b2-44da-8b09-7562ae70959c', '6a6c96a3-4742-40a1-9310-d92bd4a611b8', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('f0fff4a1-3d70-4f82-beaf-e349703d8916', '8f0275f2-17b2-44da-8b09-7562ae70959c', '23182227-c89e-411d-9e7a-484f01e8a491', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('3e901c02-46a4-4694-8ffe-41be37fd2c39', '8f0275f2-17b2-44da-8b09-7562ae70959c', '0e206088-5793-47a1-b8a2-3ad207456ee5', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('8c719f17-002d-4ea4-b6ae-77d8050eb129', '8f0275f2-17b2-44da-8b09-7562ae70959c', '6817e828-27a8-415c-8599-452a82ea5b8d', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('ca004512-2756-428d-adf8-5ee76b43b168', 'e2004791-938d-4aa7-b484-e1cb3e9c4e4c', '4266777d-b5de-4118-ab97-d2d7976108f1', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('34306d03-4c70-406d-a052-e175d0f22c04', 'e2004791-938d-4aa7-b484-e1cb3e9c4e4c', '2312e705-c44f-4e29-a12c-156913bdcf5b', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('06e454a8-5a88-4ea3-815b-1bf7cf65dd17', 'e2004791-938d-4aa7-b484-e1cb3e9c4e4c', 'f8ecb78c-414d-4c7a-84b4-76957accdbaf', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('eb2b2d59-1858-496e-bd72-8a3ed3630fda', 'e2004791-938d-4aa7-b484-e1cb3e9c4e4c', 'd6c01e9a-2463-4725-99aa-46370b5a5744', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('866c66eb-8d7a-4335-a509-0016cb04e9c5', 'e2004791-938d-4aa7-b484-e1cb3e9c4e4c', 'b25b67f5-8e20-4ceb-b46a-3bbe6a02875d', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('8d8288cd-e04a-46e6-be06-a6b0a2acb97e', 'e2004791-938d-4aa7-b484-e1cb3e9c4e4c', '54f85f62-ea07-49d1-a6f6-a8a61351bbf5', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('0a260ef8-cedc-4488-b1d9-21cd31bf0edf', 'e2004791-938d-4aa7-b484-e1cb3e9c4e4c', 'bd16216d-9566-40d8-881c-a4d4549b3435', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('d45e2b23-12c4-49bc-acc3-1af68be04a31', 'e2004791-938d-4aa7-b484-e1cb3e9c4e4c', '7863e306-9363-433f-a652-bb785a31da7a', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('6863aafb-c494-486d-ad7a-d28de7394ce2', 'e2004791-938d-4aa7-b484-e1cb3e9c4e4c', 'b3b3f45c-f2a3-4258-8701-278a8ae6c213', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('e724d9b8-1e25-417a-a6ab-6f0b2af41213', 'e2004791-938d-4aa7-b484-e1cb3e9c4e4c', '96eb809f-b577-488e-9395-e2995de19452', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('9f04b6aa-7672-4c0e-9c6e-0d97d3290646', 'e2004791-938d-4aa7-b484-e1cb3e9c4e4c', '0e206088-5793-47a1-b8a2-3ad207456ee5', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('256ba3db-1266-49a6-a3a1-dc6d92d796d3', '25f820d3-257b-4c2f-89a1-68d7f48059b0', '7d1d61de-1b55-4b2d-8012-ff6bdf59a064', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('2646d5d2-9c0d-40b1-8bb0-e333a0011755', '25f820d3-257b-4c2f-89a1-68d7f48059b0', '2312e705-c44f-4e29-a12c-156913bdcf5b', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('73c21177-3ee5-4728-90f8-ad723c525bab', '25f820d3-257b-4c2f-89a1-68d7f48059b0', 'd6c01e9a-2463-4725-99aa-46370b5a5744', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('510c38d0-29f4-477e-aec4-a1650ab6611f', '25f820d3-257b-4c2f-89a1-68d7f48059b0', '580dcb41-939e-4ae4-b56b-c0f2623ead9b', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('a7d483b5-dd60-4151-96f7-0698dbe25475', '25f820d3-257b-4c2f-89a1-68d7f48059b0', '7863e306-9363-433f-a652-bb785a31da7a', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('95f7bff9-0041-42c4-bdc3-1acd22beb743', '25f820d3-257b-4c2f-89a1-68d7f48059b0', '2baeb1f0-ea20-49e7-a587-c2a07dbc4d69', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('67f671b7-8d63-4b37-9f00-7e506d972315', '25f820d3-257b-4c2f-89a1-68d7f48059b0', 'b3b3f45c-f2a3-4258-8701-278a8ae6c213', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('e6f45419-a6d5-4c11-abe6-fa5e3cf86638', '25f820d3-257b-4c2f-89a1-68d7f48059b0', '96eb809f-b577-488e-9395-e2995de19452', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('b7c779c2-6cd1-4acf-aa50-f32a2e4560ac', '25f820d3-257b-4c2f-89a1-68d7f48059b0', '0e206088-5793-47a1-b8a2-3ad207456ee5', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('ad519c53-a5a3-4dfe-b5ab-7e8b6573de11', '6bf84dc4-c8aa-42b1-acc3-518117e1ec1f', '7d1d61de-1b55-4b2d-8012-ff6bdf59a064', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('4f22368e-56e2-4b33-9463-a6582e168d3e', '6bf84dc4-c8aa-42b1-acc3-518117e1ec1f', '2312e705-c44f-4e29-a12c-156913bdcf5b', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('aa5fa5ec-8efc-4539-9a53-fb6dfd2d200a', '6bf84dc4-c8aa-42b1-acc3-518117e1ec1f', 'd6c01e9a-2463-4725-99aa-46370b5a5744', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('2430c09c-08e3-4e12-90f2-fcb54c31b2fe', '6bf84dc4-c8aa-42b1-acc3-518117e1ec1f', '580dcb41-939e-4ae4-b56b-c0f2623ead9b', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('dd902614-cd51-46d6-85c6-4674840e8985', '6bf84dc4-c8aa-42b1-acc3-518117e1ec1f', '7863e306-9363-433f-a652-bb785a31da7a', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('71e9ce26-08f0-435a-9d33-768f5c0e9e00', '6bf84dc4-c8aa-42b1-acc3-518117e1ec1f', 'b3b3f45c-f2a3-4258-8701-278a8ae6c213', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('b1e5c58d-bbc6-452f-9232-f4b2b8c62264', '6bf84dc4-c8aa-42b1-acc3-518117e1ec1f', '96eb809f-b577-488e-9395-e2995de19452', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('66926ef4-2745-40fe-9885-dcc355d7e4ff', '6bf84dc4-c8aa-42b1-acc3-518117e1ec1f', '0e206088-5793-47a1-b8a2-3ad207456ee5', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('896f0ab7-0841-4840-9bac-b7b7d6329edd', '66aeb895-71f7-430f-952e-9963b2a197f9', '7d1d61de-1b55-4b2d-8012-ff6bdf59a064', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('76bc52e0-b6af-42ba-8a0b-fac6b029198c', '66aeb895-71f7-430f-952e-9963b2a197f9', '2312e705-c44f-4e29-a12c-156913bdcf5b', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('d71876ce-05fe-4314-8df5-8cddeae54bbc', '66aeb895-71f7-430f-952e-9963b2a197f9', 'd6c01e9a-2463-4725-99aa-46370b5a5744', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('9ad506fb-801a-488e-a069-d2543b272bb5', '66aeb895-71f7-430f-952e-9963b2a197f9', '580dcb41-939e-4ae4-b56b-c0f2623ead9b', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('7ac766ab-31f6-4ca4-b11f-5b0b6d7c81d4', '66aeb895-71f7-430f-952e-9963b2a197f9', '7863e306-9363-433f-a652-bb785a31da7a', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('9d5058b4-9443-4d85-9282-e7456f0933a9', '66aeb895-71f7-430f-952e-9963b2a197f9', '2baeb1f0-ea20-49e7-a587-c2a07dbc4d69', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('dc9e86cf-0c0d-4373-9b3e-8fe1dfb2a3fa', '66aeb895-71f7-430f-952e-9963b2a197f9', 'b3b3f45c-f2a3-4258-8701-278a8ae6c213', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('36c949e0-49e4-4d56-97c4-96a018007d82', '66aeb895-71f7-430f-952e-9963b2a197f9', '96eb809f-b577-488e-9395-e2995de19452', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('5c405ac6-66c5-4647-8112-1e1bbbf9d55b', '66aeb895-71f7-430f-952e-9963b2a197f9', '0e206088-5793-47a1-b8a2-3ad207456ee5', '2026-07-28 16:40:15.30068+00', '00000000-0000-0000-0000-000000000001');
INSERT INTO public.role_permissions VALUES ('85f2ce07-906b-475f-9b24-fee7d622a24d', '6f0bd9b2-296b-4bf0-8040-6e82e11b35ac', 'b7a49f44-26d8-4be1-9644-4d9aafb3f24e', '2026-07-28 16:45:39.000542+00', '00000000-0000-0000-0000-000000000001');


--
-- Data for Name: tenants; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.tenants VALUES ('00000000-0000-0000-0000-000000000001', 'default', 'Default Tenant', 'Default', 'active', NULL, NULL, 'Asia/Kolkata', NULL, NULL, NULL, NULL, NULL, '2026-07-28 16:40:27.603644+00', '2026-07-28 16:40:27.603644+00', NULL, NULL, '00000000-0000-0000-0000-000000000001');


--
-- Data for Name: feature_catalog; Type: TABLE DATA; Schema: public; Owner: -
-- Default feature package for the canonical local reset.
--

WITH default_tenant AS (
    SELECT '00000000-0000-0000-0000-000000000001'::uuid AS id
),
feature_keys AS (
    SELECT unnest(ARRAY[
        'ai_features_enabled',
        'alumni_giving_analytics_export_enabled',
        'alumni_giving_audit_siem_export_enabled',
        'alumni_giving_enabled',
        'alumni_giving_recurring_enabled',
        'breach_workflow_enabled',
        'career_fit_enabled',
        'content_reports_enabled',
        'cookie_consent_enabled',
        'event_payments_enabled',
        'gdpr_rights_enabled',
        'group_campaigns_enabled',
        'jobs_enabled',
        'mentor_match_ai_enabled',
        'mentorship_enabled',
        'message_search_enabled',
        'offer_letters_enabled',
        'placements_enabled',
        'privacy_center_enabled',
        'profile_genie_enabled',
        'support_assistant_enabled',
        'user_warnings_enabled',
        'viewProfileAsPreview',
        'admin_console_enabled',
        'events_enabled',
        'directory_enabled',
        'notifications_enabled'
    ]) AS feature_key
),
inserted_catalog AS (
    INSERT INTO public.feature_catalog (feature_key, display_name, description, is_active, created_at, tenant_id)
    SELECT fk.feature_key,
           initcap(replace(replace(fk.feature_key, '_enabled', ''), '_', ' ')),
           'Canonical feature flag',
           true,
           now(),
           dt.id
    FROM feature_keys fk, default_tenant dt
    ON CONFLICT (feature_key) DO UPDATE SET is_active = EXCLUDED.is_active
    RETURNING id, feature_key
),
inserted_package AS (
    INSERT INTO public.packages (package_key, display_name, description, is_active, created_at, tenant_id)
    SELECT 'default', 'Default Package', 'Default feature package for all tenants', true, now(), dt.id
    FROM default_tenant dt
    ON CONFLICT (package_key) DO NOTHING
    RETURNING id
),
inserted_package_features AS (
    INSERT INTO public.package_features (package_id, feature_id, created_at, tenant_id)
    SELECT p.id, fc.id, now(), dt.id
    FROM inserted_package p, inserted_catalog fc, default_tenant dt
    ON CONFLICT (package_id, feature_id) DO NOTHING
    RETURNING 1
),
inserted_flags AS (
    INSERT INTO public.feature_flags (key, enabled, created_at, updated_at, tenant_id)
    SELECT fc.feature_key,
           CASE WHEN fc.feature_key IN ('ai_features_enabled', 'mentor_match_ai_enabled', 'career_fit_enabled', 'profile_genie_enabled', 'breach_workflow_enabled') THEN false ELSE true END,
           now(),
           now(),
           dt.id
    FROM inserted_catalog fc, default_tenant dt
    ON CONFLICT (key) DO UPDATE SET enabled = EXCLUDED.enabled, updated_at = EXCLUDED.updated_at
    RETURNING 1
),
inserted_entitlement AS (
    INSERT INTO public.tenant_entitlements (tenant_id, package_id, source, is_active, starts_at, configured_at)
    SELECT dt.id, p.id, 'seed', true, now(), now()
    FROM default_tenant dt, inserted_package p
    ON CONFLICT (tenant_id, package_id) DO NOTHING
    RETURNING 1
)
SELECT 1;


--
-- PostgreSQL database dump complete
--


