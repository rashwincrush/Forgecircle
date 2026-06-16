# Sample Message Attachments

**Purpose:** Documentation for sample message attachment files to be uploaded to Supabase Storage

**Run ID:** e2e_20260605_golden_001

---

## Attachment Specifications

### Storage Path Pattern
```
messages/e2e/{e2e_run_id}/{file_name}
```

### Required Attachments

#### 1. System Design Principles PDF
- **Path:** `messages/e2e/e2e_20260605_golden_001/system_design_principles.pdf`
- **Thread:** student.approved ↔ alumni.mentor1
- **Sender:** alumni.mentor1
- **Format:** PDF
- **Description:** Document covering system design principles, microservices architecture, scalability patterns
- **Context:** Shared by mentor to student as learning resource

#### 2. Student Resume PDF
- **Path:** `messages/e2e/e2e_20260605_golden_001/student_approved_resume.pdf`
- **Thread:** student.approved ↔ employer.verified
- **Sender:** student.approved
- **Format:** PDF
- **Description:** Student's resume with project details and experience
- **Context:** Shared with employer during job application follow-up

---

## Attachment Upload Instructions

### Using Supabase Dashboard

1. Navigate to Storage in Supabase dashboard
2. Create bucket `messages` if not exists
3. Set bucket policies to allow authenticated users to upload
4. Upload files to respective paths

### Using Supabase CLI

```bash
# Upload message attachments
supabase storage upload --bucket messages --path messages/e2e/e2e_20260605_golden_001/system_design_principles.pdf ./system_design_principles.pdf
supabase storage upload --bucket messages --path messages/e2e/e2e_20260605_golden_001/student_approved_resume.pdf ./student_approved_resume.pdf
```

### Using SQL

```sql
-- Upload attachments via storage API (requires signed URLs)
-- This is typically done via frontend or backend, not directly in SQL
```

---

## Placeholder Attachments

For testing purposes, you can use placeholder files from services like:

- **PDF Placeholder:** https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf
- **Sample Resume:** Use the resume files created in `scripts/sample_resumes/`

### Example Placeholder URLs

```sql
-- Update messages with placeholder attachment URLs
UPDATE public.dm_messages 
SET attachment_url = 'https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf',
    attachment_name = 'system_design_principles.pdf'
WHERE id = (SELECT id FROM public.dm_messages WHERE attachment_name = 'system_design_principles.pdf' AND e2e_run_id = 'e2e_20260605_golden_001' LIMIT 1);

UPDATE public.dm_messages 
SET attachment_url = 'https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf',
    attachment_name = 'student_approved_resume.pdf'
WHERE id = (SELECT id FROM public.dm_messages WHERE attachment_name = 'student_approved_resume.pdf' AND e2e_run_id = 'e2e_20260605_golden_001' LIMIT 1);
```

---

## Attachment Validation

### Verify Attachments in Messages

```sql
-- Check messages with attachments
SELECT 
  dm.id,
  dm.thread_id,
  p.email as sender_email,
  dm.attachment_name,
  dm.attachment_url,
  dm.created_at
FROM public.dm_messages dm
JOIN public.profiles p ON dm.sender_id = p.id
WHERE dm.e2e_run_id = 'e2e_20260605_golden_001'
  AND dm.attachment_url IS NOT NULL
ORDER BY dm.created_at;
```

### Verify Attachment URLs are Accessible

```sql
-- Check attachment URL format
SELECT 
  dm.attachment_name,
  dm.attachment_url,
  CASE 
    WHEN dm.attachment_url LIKE 'messages/e2e/%' THEN 'PASS - correct path format'
    ELSE 'FAIL - incorrect path format'
  END as status
FROM public.dm_messages dm
WHERE dm.e2e_run_id = 'e2e_20260605_golden_001'
  AND dm.attachment_url IS NOT NULL;
```

---

## Attachment Cleanup

To clean up test attachments after testing:

```sql
-- Update messages to remove attachment URLs
UPDATE public.dm_messages 
SET attachment_url = NULL,
    attachment_name = NULL
WHERE e2e_run_id = 'e2e_20260605_golden_001';

-- Delete attachments from storage (via Supabase Dashboard or CLI)
supabase storage rm --bucket messages messages/e2e/e2e_20260605_golden_001
```

---

## Notes

- Attachments should be PDF format for documents
- Recommended max file size: 10MB
- Use descriptive file names
- Ensure attachments are appropriate for professional context
- Attachment URLs should follow the path pattern for consistent organization
- RLS policies should restrict attachment access to thread participants only
