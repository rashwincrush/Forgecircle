-- Update profiles.id from old to new UUIDs
WITH id_map(old_id, new_id) AS (VALUES (00000001-0000-0000-0000-000000000001, 2b761551-bd28-4e11-84e8-2a697aaa451d), (00000001-0000-0000-0000-000000000002, 7bd4604a-2b49-4f21-b6bc-a236876bd2d5), (00000001-0000-0000-0000-000000000003, 82bcc0ee-6546-4332-9c71-2650271539e9), (00000001-0000-0000-0000-000000000004, ebda4c0c-eb21-45a1-8fb1-a7b7766fae1b), (00000002-0000-0000-0000-000000000002, bd5307f6-6d99-4fdd-a89d-a91c31ebd284), (00000001-0000-0000-0000-000000000005, c3bbb0aa-fb60-4b09-9fa9-cb6203642d1f), (00000002-0000-0000-0000-000000000001, 78ae2eba-991b-43ac-a9b5-87c3e03a887c), (00000002-0000-0000-0000-000000000003, 6c866711-83d7-4989-a72f-185cdd4f8a1c), (00000002-0000-0000-0000-000000000004, 24b33e48-6cab-42ca-930d-2175b7012ca8), (00000002-0000-0000-0000-000000000005, 36e47680-d722-451e-99e9-c2b0431e8e64), (00000003-0000-0000-0000-000000000003, c743a2f8-e149-4e76-8378-617cdf9fcf65), (00000003-0000-0000-0000-000000000005, df8dcb39-b4ea-4e5c-8f58-eaadceee7715), (00000004-0000-0000-0000-000000000003, 29ecaa16-f80a-45ba-867f-e7a489bf859a), (00000004-0000-0000-0000-000000000005, 5c7f45b1-5621-4b9e-aeaf-580008af128f), (00000005-0000-0000-0000-000000000002, a39c9658-bf0a-4b2d-a553-8fd9abd3bad7), (00000005-0000-0000-0000-000000000005, de0a21da-de85-44aa-a469-53fbffc7d3f4), (00000006-0000-0000-0000-000000000002, f84af93c-cacb-4dc6-a3c8-380769d17c7c), (00000006-0000-0000-0000-000000000005, b1d7add1-c2f4-4e90-80df-4fa2fa11687b), (00000003-0000-0000-0000-000000000001, c516da6f-ca92-432e-b56f-224bd339aa37), (00000003-0000-0000-0000-000000000002, 3f16f37b-2753-4671-b60d-e61bc9da4f42), (00000003-0000-0000-0000-000000000004, be5302e8-cac2-48d3-a8a1-93af0ce1ef8d), (00000004-0000-0000-0000-000000000002, 240def41-3aa7-4f13-969d-e267cc3be9e1), (00000004-0000-0000-0000-000000000004, bead7a63-866f-45fb-8bf4-8db2335bf84f), (00000005-0000-0000-0000-000000000003, 338af301-273e-4137-ad71-fac698ed08d5), (00000005-0000-0000-0000-000000000004, 794b5511-4b25-446c-b1d8-e75f6963129d), (00000006-0000-0000-0000-000000000003, c9f2afed-2cb4-44fa-a023-cbbb5ff1a8b3), (00000006-0000-0000-0000-000000000004, 4db8bc3a-6a84-4557-921d-37c541b73cd2))
UPDATE profiles p SET id = m.new_id FROM id_map m WHERE p.id = m.old_id;

-- Update all other tables with user_id FKs
WITH id_map(old_id, new_id) AS (VALUES (00000001-0000-0000-0000-000000000001, 2b761551-bd28-4e11-84e8-2a697aaa451d), (00000001-0000-0000-0000-000000000002, 7bd4604a-2b49-4f21-b6bc-a236876bd2d5), (00000001-0000-0000-0000-000000000003, 82bcc0ee-6546-4332-9c71-2650271539e9), (00000001-0000-0000-0000-000000000004, ebda4c0c-eb21-45a1-8fb1-a7b7766fae1b), (00000002-0000-0000-0000-000000000002, bd5307f6-6d99-4fdd-a89d-a91c31ebd284), (00000001-0000-0000-0000-000000000005, c3bbb0aa-fb60-4b09-9fa9-cb6203642d1f), (00000002-0000-0000-0000-000000000001, 78ae2eba-991b-43ac-a9b5-87c3e03a887c), (00000002-0000-0000-0000-000000000003, 6c866711-83d7-4989-a72f-185cdd4f8a1c), (00000002-0000-0000-0000-000000000004, 24b33e48-6cab-42ca-930d-2175b7012ca8), (00000002-0000-0000-0000-000000000005, 36e47680-d722-451e-99e9-c2b0431e8e64), (00000003-0000-0000-0000-000000000003, c743a2f8-e149-4e76-8378-617cdf9fcf65), (00000003-0000-0000-0000-000000000005, df8dcb39-b4ea-4e5c-8f58-eaadceee7715), (00000004-0000-0000-0000-000000000003, 29ecaa16-f80a-45ba-867f-e7a489bf859a), (00000004-0000-0000-0000-000000000005, 5c7f45b1-5621-4b9e-aeaf-580008af128f), (00000005-0000-0000-0000-000000000002, a39c9658-bf0a-4b2d-a553-8fd9abd3bad7), (00000005-0000-0000-0000-000000000005, de0a21da-de85-44aa-a469-53fbffc7d3f4), (00000006-0000-0000-0000-000000000002, f84af93c-cacb-4dc6-a3c8-380769d17c7c), (00000006-0000-0000-0000-000000000005, b1d7add1-c2f4-4e90-80df-4fa2fa11687b), (00000003-0000-0000-0000-000000000001, c516da6f-ca92-432e-b56f-224bd339aa37), (00000003-0000-0000-0000-000000000002, 3f16f37b-2753-4671-b60d-e61bc9da4f42), (00000003-0000-0000-0000-000000000004, be5302e8-cac2-48d3-a8a1-93af0ce1ef8d), (00000004-0000-0000-0000-000000000002, 240def41-3aa7-4f13-969d-e267cc3be9e1), (00000004-0000-0000-0000-000000000004, bead7a63-866f-45fb-8bf4-8db2335bf84f), (00000005-0000-0000-0000-000000000003, 338af301-273e-4137-ad71-fac698ed08d5), (00000005-0000-0000-0000-000000000004, 794b5511-4b25-446c-b1d8-e75f6963129d), (00000006-0000-0000-0000-000000000003, c9f2afed-2cb4-44fa-a023-cbbb5ff1a8b3), (00000006-0000-0000-0000-000000000004, 4db8bc3a-6a84-4557-921d-37c541b73cd2))
UPDATE notifications SET recipient_id = m.new_id FROM id_map m WHERE recipient_id = m.old_id;
UPDATE notifications SET actor_id = m.new_id FROM id_map m WHERE actor_id = m.old_id;
UPDATE activity_events SET actor_id = m.new_id FROM id_map m WHERE actor_id = m.old_id;
UPDATE activity_events SET target_user_id = m.new_id FROM id_map m WHERE target_user_id = m.old_id;
UPDATE messages SET sender_id = m.new_id FROM id_map m WHERE sender_id = m.old_id;
UPDATE messages SET recipient_id = m.new_id FROM id_map m WHERE recipient_id = m.old_id;
UPDATE connections SET requester_id = m.new_id FROM id_map m WHERE requester_id = m.old_id;
UPDATE connections SET receiver_id = m.new_id FROM id_map m WHERE receiver_id = m.old_id;
UPDATE directory_audit_logs SET actor_id = m.new_id FROM id_map m WHERE actor_id = m.old_id;
UPDATE profile_bookmarks SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE profile_views SET viewer_id = m.new_id FROM id_map m WHERE viewer_id = m.old_id;
UPDATE profile_views SET viewed_id = m.new_id FROM id_map m WHERE viewed_id = m.old_id;
UPDATE event_attendees SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE event_rsvps SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE events SET organizer_id = m.new_id FROM id_map m WHERE organizer_id = m.old_id;
UPDATE jobs SET posted_by = m.new_id FROM id_map m WHERE posted_by = m.old_id;
UPDATE job_applications SET applicant_id = m.new_id FROM id_map m WHERE applicant_id = m.old_id;
UPDATE job_bookmarks SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE mentorships SET mentor_id = m.new_id FROM id_map m WHERE mentor_id = m.old_id;
UPDATE mentorships SET mentee_id = m.new_id FROM id_map m WHERE mentee_id = m.old_id;
UPDATE mentorship_sessions SET mentor_id = m.new_id FROM id_map m WHERE mentor_id = m.old_id;
UPDATE mentorship_sessions SET mentee_id = m.new_id FROM id_map m WHERE mentee_id = m.old_id;
UPDATE networking_group_members SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE networking_groups SET created_by = m.new_id FROM id_map m WHERE created_by = m.old_id;
UPDATE group_invitations SET inviter_id = m.new_id FROM id_map m WHERE inviter_id = m.old_id;
UPDATE group_invitations SET invitee_id = m.new_id FROM id_map m WHERE invitee_id = m.old_id;
UPDATE news SET author_id = m.new_id FROM id_map m WHERE author_id = m.old_id;
UPDATE news_comments SET author_id = m.new_id FROM id_map m WHERE author_id = m.old_id;
UPDATE support_tickets SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE support_ticket_messages SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE alumni_giving_contributions SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE resume_profiles SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE offer_letters SET applicant_id = m.new_id FROM id_map m WHERE applicant_id = m.old_id;
UPDATE offer_letters SET employer_id = m.new_id FROM id_map m WHERE employer_id = m.old_id;
UPDATE admin_actions SET admin_id = m.new_id FROM id_map m WHERE admin_id = m.old_id;
UPDATE admin_analytics_audit_log SET admin_id = m.new_id FROM id_map m WHERE admin_id = m.old_id;
UPDATE feature_flags SET created_by = m.new_id FROM id_map m WHERE created_by = m.old_id;
UPDATE tenant_feature_flags SET updated_by = m.new_id FROM id_map m WHERE updated_by = m.old_id;
UPDATE companies SET created_by = m.new_id FROM id_map m WHERE created_by = m.old_id;
UPDATE company_team_members SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE placement_drives SET created_by = m.new_id FROM id_map m WHERE created_by = m.old_id;
UPDATE user_data_exports SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE data_subject_requests SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE privacy_consents SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE payment_rate_limits SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE event_payment_records SET user_id = m.new_id FROM id_map m WHERE user_id = m.old_id;
UPDATE dm_messages SET sender_id = m.new_id FROM id_map m WHERE sender_id = m.old_id;
UPDATE dm_threads SET user1_id = m.new_id FROM id_map m WHERE user1_id = m.old_id;
UPDATE dm_threads SET user2_id = m.new_id FROM id_map m WHERE user2_id = m.old_id;
