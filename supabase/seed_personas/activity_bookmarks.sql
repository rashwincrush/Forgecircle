-- Profile Bookmarks --
INSERT INTO profile_bookmarks (user_id, profile_id, notes, created_at) VALUES
  ('00000002-0000-0000-0000-000000000001', '00000001-0000-0000-0000-000000000001', 'Great mentor for system design', now() - interval '6 days'),
  ('00000002-0000-0000-0000-000000000001', '00000001-0000-0000-0000-000000000002', 'PM career path reference', now() - interval '6 days'),
  ('00000002-0000-0000-0000-000000000002', '00000001-0000-0000-0000-000000000004', 'Design career inspiration', now() - interval '4 days'),
  ('00000002-0000-0000-0000-000000000003', '00000001-0000-0000-0000-000000000003', 'Finance career guide', now() - interval '5 days'),
  ('00000002-0000-0000-0000-000000000004', '00000001-0000-0000-0000-000000000001', 'Research + industry bridge', now() - interval '6 days'),
  ('00000002-0000-0000-0000-000000000005', '00000001-0000-0000-0000-000000000002', 'Networking contact', now() - interval '10 days'),
  ('00000003-0000-0000-0000-000000000001', '00000002-0000-0000-0000-000000000001', 'Strong DSA profile, shortlist for Google', now() - interval '3 days'),
  ('00000003-0000-0000-0000-000000000001', '00000002-0000-0000-0000-000000000002', 'ML experience, good for research roles', now() - interval '2 days'),
  ('00000003-0000-0000-0000-000000000002', '00000002-0000-0000-0000-000000000004', 'Research publications, unique candidate', now() - interval '4 days'),
  ('00000004-0000-0000-0000-000000000001', '00000002-0000-0000-0000-000000000001', 'Top performer, TCS eligible', now() - interval '2 days'),
  ('00000004-0000-0000-0000-000000000001', '00000002-0000-0000-0000-000000000003', 'Needs placement support', now() - interval '8 days');