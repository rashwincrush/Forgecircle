-- ============================================================================
-- Test Direct Messages Seed Script
-- ============================================================================
-- Purpose: Create 30+ test DM messages for E2E testing
-- 
-- Run ID: e2e_20260605_golden_001
-- 
-- Messages Created:
-- - Thread 1: student.approved ↔ alumni.mentor1 (8 messages)
-- - Thread 2: student.approved ↔ employer.verified (8 messages)
-- - Thread 3: alumni.mentor1 ↔ alumni.mentor2 (8 messages)
-- - Thread 4: student.approved ↔ student.additional (8 messages)
-- - Total: 32 messages
-- - Alternate senders
-- - Include text messages and file attachments
--
-- USAGE:
-- Run this script after seeding DM threads and participants
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_e2e_run_id TEXT := 'e2e_20260605_golden_001';
  v_timestamp TIMESTAMP := now();
  
  -- Thread IDs
  v_thread1_id UUID;
  v_thread2_id UUID;
  v_thread3_id UUID;
  v_thread4_id UUID;
  
  -- User IDs
  v_student_approved_id UUID;
  v_student_additional_id UUID;
  v_alumni_mentor1_id UUID;
  v_alumni_mentor2_id UUID;
  v_employer_verified_id UUID;
  
  -- Message ID
  v_message_id UUID;
  
BEGIN
  RAISE NOTICE '=== Test DM Messages Seed Started ===';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  
  -- Get thread IDs
  SELECT id INTO v_thread1_id FROM public.dm_threads WHERE e2e_run_id = v_e2e_run_id ORDER BY created_at LIMIT 1 OFFSET 0;
  SELECT id INTO v_thread2_id FROM public.dm_threads WHERE e2e_run_id = v_e2e_run_id ORDER BY created_at LIMIT 1 OFFSET 1;
  SELECT id INTO v_thread3_id FROM public.dm_threads WHERE e2e_run_id = v_e2e_run_id ORDER BY created_at LIMIT 1 OFFSET 2;
  SELECT id INTO v_thread4_id FROM public.dm_threads WHERE e2e_run_id = v_e2e_run_id ORDER BY created_at LIMIT 1 OFFSET 3;
  
  -- Get user IDs
  SELECT id INTO v_student_approved_id FROM public.profiles WHERE email = 'student.approved.e2e.20260605@alumni-test.local';
  SELECT id INTO v_student_additional_id FROM public.profiles WHERE email = 'student.additional.e2e.20260605@alumni-test.local';
  SELECT id INTO v_alumni_mentor1_id FROM public.profiles WHERE email = 'alumni.mentor1.e2e.20260605@alumni-test.local';
  SELECT id INTO v_alumni_mentor2_id FROM public.profiles WHERE email = 'alumni.mentor2.e2e.20260605@alumni-test.local';
  SELECT id INTO v_employer_verified_id FROM public.profiles WHERE email = 'employer.verified.e2e.20260605@alumni-test.local';
  
  IF v_thread1_id IS NULL OR v_thread2_id IS NULL OR v_thread3_id IS NULL OR v_thread4_id IS NULL THEN
    RAISE EXCEPTION 'Required threads not found. Please run seed_test_dm_threads.sql first.';
  END IF;
  
  -- ============================================================================
  -- Thread 1: student.approved ↔ alumni.mentor1 (8 messages)
  -- ============================================================================
  
  -- Message 1: student.approved
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread1_id,
    v_student_approved_id,
    'Hi! I saw your profile and I''m really interested in your work in backend engineering. Would you be open to mentoring me?',
    v_timestamp - interval '7 days',
    v_e2e_run_id
  );
  
  -- Message 2: alumni.mentor1
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread1_id,
    v_alumni_mentor1_id,
    'Hello! Thank you for reaching out. I''d be happy to mentor you. Can you tell me more about your background and what you''re looking to learn?',
    v_timestamp - interval '6 days',
    v_e2e_run_id
  );
  
  -- Message 3: student.approved
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread1_id,
    v_student_approved_id,
    'I''m a final year Computer Science student. I''ve been working with React and Node.js, and I want to improve my backend skills, especially in system design and scalability.',
    v_timestamp - interval '5 days',
    v_e2e_run_id
  );
  
  -- Message 4: alumni.mentor1
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread1_id,
    v_alumni_mentor1_id,
    'That''s great! Backend engineering is a fantastic field. I have 10 years of experience building scalable systems. Let me share some resources with you.',
    v_timestamp - interval '4 days',
    v_e2e_run_id
  );
  
  -- Message 5: alumni.mentor1 (with attachment)
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    attachment_url,
    attachment_name,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread1_id,
    v_alumni_mentor1_id,
    'Here''s a document I put together on system design principles. It should give you a good foundation to start with.',
    'messages/e2e/e2e_20260605_golden_001/system_design_principles.pdf',
    'system_design_principles.pdf',
    v_timestamp - interval '3 days',
    v_e2e_run_id
  );
  
  -- Message 6: student.approved
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread1_id,
    v_student_approved_id,
    'Thank you so much! This is exactly what I needed. I''ll go through it and come back with questions.',
    v_timestamp - interval '2 days',
    v_e2e_run_id
  );
  
  -- Message 7: student.approved
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread1_id,
    v_student_approved_id,
    'I read through the document and it was very helpful! I have a question about microservices - when should we use them vs a monolith?',
    v_timestamp - interval '1 day',
    v_e2e_run_id
  );
  
  -- Message 8: alumni.mentor1
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread1_id,
    v_alumni_mentor1_id,
    'Great question! Microservices are ideal when you have a large team, need independent scaling, or have clear domain boundaries. Start with a monolith and break it down when you hit specific pain points.',
    v_timestamp,
    v_e2e_run_id
  );
  
  RAISE NOTICE '✓ Created 8 messages for Thread 1';
  
  -- ============================================================================
  -- Thread 2: student.approved ↔ employer.verified (8 messages)
  -- ============================================================================
  
  -- Message 1: student.approved
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread2_id,
    v_student_approved_id,
    'Hi! I applied for the Senior Backend Engineer position at your company. I wanted to follow up on my application.',
    v_timestamp - interval '6 days',
    v_e2e_run_id
  );
  
  -- Message 2: employer.verified
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread2_id,
    v_employer_verified_id,
    'Hello! Thanks for reaching out. We received your application and it looks promising. Our team is currently reviewing applications and we should get back to you by next week.',
    v_timestamp - interval '5 days',
    v_e2e_run_id
  );
  
  -- Message 3: student.approved
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread2_id,
    v_student_approved_id,
    'That sounds good! I''m very excited about this opportunity. Is there anything specific you''d like me to prepare for the interview?',
    v_timestamp - interval '4 days',
    v_e2e_run_id
  );
  
  -- Message 4: employer.verified
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread2_id,
    v_employer_verified_id,
    'We typically ask candidates to solve a system design problem and do some coding. Focus on your Node.js experience and be ready to discuss your past projects.',
    v_timestamp - interval '3 days',
    v_e2e_run_id
  );
  
  -- Message 5: student.approved
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread2_id,
    v_student_approved_id,
    'Perfect! I have experience with both. I built a full-stack e-commerce platform for my final year project using Node.js and React.',
    v_timestamp - interval '2 days',
    v_e2e_run_id
  );
  
  -- Message 6: student.approved (with attachment)
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    attachment_url,
    attachment_name,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread2_id,
    v_student_approved_id,
    'Here''s my resume with more details about my projects and experience.',
    'messages/e2e/e2e_20260605_golden_001/student_approved_resume.pdf',
    'student_approved_resume.pdf',
    v_timestamp - interval '1 day',
    v_e2e_run_id
  );
  
  -- Message 7: employer.verified
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread2_id,
    v_employer_verified_id,
    'Thanks for sharing! Your project looks impressive. We''ll be in touch soon to schedule an interview.',
    v_timestamp - interval '12 hours',
    v_e2e_run_id
  );
  
  -- Message 8: student.approved
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread2_id,
    v_student_approved_id,
    'Thank you! I look forward to hearing from you. Please let me know if you need any additional information.',
    v_timestamp,
    v_e2e_run_id
  );
  
  RAISE NOTICE '✓ Created 8 messages for Thread 2';
  
  -- ============================================================================
  -- Thread 3: alumni.mentor1 ↔ alumni.mentor2 (8 messages)
  -- ============================================================================
  
  -- Message 1: alumni.mentor1
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread3_id,
    v_alumni_mentor1_id,
    'Hey! I saw your work on AI/ML and it''s really impressive. Are you working on any interesting projects right now?',
    v_timestamp - interval '5 days',
    v_e2e_run_id
  );
  
  -- Message 2: alumni.mentor2
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread3_id,
    v_alumni_mentor2_id,
    'Hi! Thanks! Yes, I''m working on a deep learning model for medical image analysis. It''s challenging but very rewarding.',
    v_timestamp - interval '4 days',
    v_e2e_run_id
  );
  
  -- Message 3: alumni.mentor1
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread3_id,
    v_alumni_mentor1_id,
    'That sounds fascinating! What framework are you using? I''ve been exploring PyTorch lately.',
    v_timestamp - interval '3 days',
    v_e2e_run_id
  );
  
  -- Message 4: alumni.mentor2
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread3_id,
    v_alumni_mentor2_id,
    'I''m using TensorFlow. PyTorch is great too! What are you working on these days?',
    v_timestamp - interval '2 days',
    v_e2e_run_id
  );
  
  -- Message 5: alumni.mentor1
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread3_id,
    v_alumni_mentor1_id,
    'I''m working on scaling a microservices architecture. It''s quite different from AI work but equally challenging in its own way.',
    v_timestamp - interval '1 day',
    v_e2e_run_id
  );
  
  -- Message 6: alumni.mentor2
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread3_id,
    v_alumni_mentor2_id,
    'Interesting! We should collaborate sometime. I could help with AI aspects and you could help with the infrastructure side.',
    v_timestamp - interval '12 hours',
    v_e2e_run_id
  );
  
  -- Message 7: alumni.mentor1
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread3_id,
    v_alumni_mentor1_id,
    'That sounds like a great idea! Let me know if you have any specific projects in mind. I''d love to collaborate.',
    v_timestamp - interval '6 hours',
    v_e2e_run_id
  );
  
  -- Message 8: alumni.mentor2
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread3_id,
    v_alumni_mentor2_id,
    'I''ll think about it and get back to you with some ideas. Let''s catch up soon!',
    v_timestamp,
    v_e2e_run_id
  );
  
  RAISE NOTICE '✓ Created 8 messages for Thread 3';
  
  -- ============================================================================
  -- Thread 4: student.approved ↔ student.additional (8 messages)
  -- ============================================================================
  
  -- Message 1: student.approved
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread4_id,
    v_student_approved_id,
    'Hey! Are you going to the Alumni Networking Dinner next week?',
    v_timestamp - interval '4 days',
    v_e2e_run_id
  );
  
  -- Message 2: student.additional
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread4_id,
    v_student_additional_id,
    'Yes! I already RSVP''d. It should be a great opportunity to network with alumni.',
    v_timestamp - interval '3 days',
    v_e2e_run_id
  );
  
  -- Message 3: student.approved
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread4_id,
    v_student_approved_id,
    'Great! I RSVP''d too. I''m hoping to connect with some alumni from my field. Are you looking for anything specific?',
    v_timestamp - interval '2 days',
    v_e2e_run_id
  );
  
  -- Message 4: student.additional
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread4_id,
    v_student_additional_id,
    'I''m looking for internship opportunities. I heard some alumni might be hiring. What about you?',
    v_timestamp - interval '1 day',
    v_e2e_run_id
  );
  
  -- Message 5: student.approved
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread4_id,
    v_student_approved_id,
    'I''m mostly looking to learn from their experiences. I already applied to a few companies through the platform.',
    v_timestamp - interval '12 hours',
    v_e2e_run_id
  );
  
  -- Message 6: student.additional
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread4_id,
    v_student_additional_id,
    'Nice! Which companies did you apply to? I''m still looking for good opportunities.',
    v_timestamp - interval '6 hours',
    v_e2e_run_id
  );
  
  -- Message 7: student.approved
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread4_id,
    v_student_approved_id,
    'I applied to Tech Corp, Verified Company Inc, and a few startups. I''m waiting to hear back from them.',
    v_timestamp - interval '3 hours',
    v_e2e_run_id
  );
  
  -- Message 8: student.additional
  v_message_id := gen_random_uuid();
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    created_at,
    e2e_run_id
  ) VALUES (
    v_message_id,
    v_thread4_id,
    v_student_additional_id,
    'Those are good companies! I should check if they have openings. Let me know if you hear back from any of them.',
    v_timestamp,
    v_e2e_run_id
  );
  
  RAISE NOTICE '✓ Created 8 messages for Thread 4';
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Test DM Messages Seed Complete ===';
  RAISE NOTICE 'Total Messages Created: 32';
  RAISE NOTICE 'Thread 1: 8 messages';
  RAISE NOTICE 'Thread 2: 8 messages';
  RAISE NOTICE 'Thread 3: 8 messages';
  RAISE NOTICE 'Thread 4: 8 messages';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE '=== Seed Complete ===';
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE '=== Seed Failed ===';
    RAISE NOTICE 'Error: %', SQLERRM;
    RAISE;
END $$;
