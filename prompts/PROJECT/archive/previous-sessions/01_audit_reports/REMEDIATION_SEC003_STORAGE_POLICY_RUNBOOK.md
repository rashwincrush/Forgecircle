# REMEDIATION_SEC003_STORAGE_POLICY_RUNBOOK

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07  
**Audit Commit Hash:** 1c577bd  
**Remediation Date:** June 7, 2026  
**Remediation Council:** Database/RLS Architect, Backend Engineer, Frontend Integration Auditor, QA/SDET Engineer, Security Auditor, Product Lifecycle Auditor, DevOps/Migration Safety Reviewer, Documentation/Evidence Reporter

---

## STORAGE POLICY RUNBOOK METHODOLOGY

**Purpose:** Manual Supabase dashboard intervention to fix public bucket listing policies  
**Reason:** MCP tools lack elevated permissions to modify storage bucket policies  
**Risk Level:** HIGH - Incorrect policy changes can break file upload/download functionality  
**Approval Required:** ✅ YES - Human approval required before manual dashboard intervention

---

## CURRENT STORAGE BUCKETS

| Bucket ID | Name | Public | File Size Limit | Allowed MIME Types | Current Risk |
|-----------|------|--------|----------------|-------------------|--------------|
| avatars | avatars | ✅ YES | 2 MB | image/jpeg, image/png, image/webp, image/jpg | ⚠️ BROAD SELECT POLICY |
| cover-letters | cover-letters | ❌ NO | 3 MB | application/pdf, application/msword, application/vnd.openxmlformats-officedocument.wordprocessingml.document | ✅ SAFE |
| event-images | event-images | ✅ YES | 2 MB | image/jpeg, image/png, image/webp | ⚠️ NEEDS VERIFICATION |
| feedback_screenshots | feedback_screenshots | ❌ NO | 2 MB | image/png, image/jpeg | ✅ SAFE |
| group_avatars | group_avatars | ✅ YES | 2 MB | image/jpeg, image/png, image/webp | ⚠️ NEEDS VERIFICATION |
| logos | logos | ✅ YES | 1 MB | image/jpeg, image/png, image/webp | ⚠️ BROAD SELECT POLICY |
| message-attachments | message-attachments | ❌ NO | 10 MB | image/jpeg, image/png, image/webp, application/pdf | ✅ SAFE |
| offer-letters | offer-letters | ❌ NO | 10 MB | application/pdf, application/msword, application/vnd.openxmlformats-officedocument.wordprocessingml.document | ✅ SAFE |
| profile-images | profile-images | ✅ YES | 2 MB | image/jpeg, image/png, image/webp, image/jpg | ⚠️ NEEDS VERIFICATION |
| resumes | resumes | ❌ NO | 3 MB | application/pdf, application/msword, application/vnd.openxmlformats-officedocument.wordprocessingml.document | ✅ SAFE |
| user-exports | user-exports | ❌ NO | 10 MB | application/json | ✅ SAFE |

---

## CURRENT STORAGE POLICIES

### **AVATARS BUCKET POLICIES**

| Policy Name | Roles | Command | Qual | With Check | Risk Level |
|-------------|-------|--------|------|------------|------------|
| avatars_d_admin_moderation | authenticated | DELETE | Admin role check | null | LOW |
| avatars_d_own | authenticated | DELETE | Owner folder check | null | LOW |
| avatars_i_own_folder | authenticated | INSERT | Owner folder check | null | LOW |
| avatars_r_own_always | authenticated | SELECT | Owner folder check | null | LOW |
| **avatars_r_public_approved** | **anon, authenticated** | **SELECT** | **bucket_id = 'avatars'** | **null** | **HIGH - BUCKET LISTING** |
| avatars_read_admin | authenticated | SELECT | Admin role check | null | LOW |

**Risky Policy:** `avatars_r_public_allowed`  
**Risk:** Allows anon and authenticated users to SELECT all objects in avatars bucket without folder restriction  
**Impact:** Bucket enumeration exposes all avatar files, potential information disclosure

---

### **LOGOS BUCKET POLICIES**

| Policy Name | Roles | Command | Qual | With Check | Risk Level |
|-------------|-------|--------|------|------------|------------|
| logos_d_admin_moderation | authenticated | DELETE | Admin role check | null | LOW |
| logos_d_own | authenticated | DELETE | Owner folder check | null | LOW |
| logos_i_own_folder | authenticated | INSERT | Owner folder check | null | LOW |
| logos_r_own_always | authenticated | SELECT | Owner folder check | null | LOW |
| **logos_r_public** | **anon, authenticated** | **SELECT** | **bucket_id = 'logos'** | **null** | **HIGH - BUCKET LISTING** |

**Risky Policy:** `logos_r_public`  
**Risk:** Allows anon and authenticated users to SELECT all objects in logos bucket without folder restriction  
**Impact:** Bucket enumeration exposes all logo files, potential information disclosure

---

### **OTHER BUCKET POLICIES (VERIFICATION NEEDED)**

**event-images, group_avatars, profile-images:** Need verification for broad SELECT policies

---

## PROPOSED POLICY REPLACEMENTS

### **AVATARS BUCKET**

**Current Risky Policy:**
```sql
CREATE POLICY "avatars_r_public_approved" ON storage.objects
FOR SELECT
TO anon, authenticated
USING (bucket_id = 'avatars');
```

**Proposed Replacement:**
```sql
-- Remove broad bucket listing policy
DROP POLICY IF EXISTS "avatars_r_public_approved" ON storage.objects;

-- Keep existing owner-based policies (safe)
-- avatars_r_own_always - Users can only see their own avatars
-- avatars_read_admin - Admins can see all avatars
```

**Rationale:** 
- Object-specific access is already enforced by folder-based policies
- Users can still access their own avatars via `avatars_r_own_always`
- Admins can still access all avatars via `avatars_read_admin`
- No legitimate use case for anon to list all avatars

---

### **LOGOS BUCKET**

**Current Risky Policy:**
```sql
CREATE POLICY "logos_r_public" ON storage.objects
FOR SELECT
TO anon, authenticated
USING (bucket_id = 'logos');
```

**Proposed Replacement:**
```sql
-- Remove broad bucket listing policy
DROP POLICY IF EXISTS "logos_r_public" ON storage.objects;

-- Keep existing owner-based policies (safe)
-- logos_r_own_always - Users can only see their own logos
-- (Add admin read policy if not present)
```

**Rationale:**
- Object-specific access is already enforced by folder-based policies
- Users can still access their own logos via `logos_r_own_always`
- No legitimate use case for anon to list all logos
- May need to add admin read policy for company management

---

## MANUAL SUPABASE DASHBOARD STEPS

### **Step 1: Access Supabase Dashboard**

1. Navigate to [https://app.supabase.com](https://app.supabase.com)
2. Select the ForgeCircle project
3. Navigate to Storage section

### **Step 2: Remove Avatars Bucket Listing Policy**

1. Click on the `avatars` bucket
2. Navigate to Policies tab
3. Find policy: `avatars_r_public_approved`
4. Click Delete/Remove
5. Confirm deletion
6. Verify that only these policies remain:
   - avatars_d_admin_moderation
   - avatars_d_own
   - avatars_i_own_folder
   - avatars_r_own_always
   - avatars_read_admin

### **Step 3: Remove Logos Bucket Listing Policy**

1. Click on the `logos` bucket
2. Navigate to Policies tab
3. Find policy: `logos_r_public`
4. Click Delete/Remove
5. Confirm deletion
6. Verify that only these policies remain:
   - logos_d_admin_moderation
   - logos_d_own
   - logos_i_own_folder
   - logos_r_own_always
7. **Optional:** Add admin read policy if needed for company management

### **Step 4: Verify Other Public Buckets**

1. Check `event-images` bucket for broad SELECT policies
2. Check `group_avatars` bucket for broad SELECT policies
3. Check `profile-images` bucket for broad SELECT policies
4. Remove any broad SELECT policies found

### **Step 5: Test File Operations**

**Test Avatar Upload:**
1. Navigate to profile page
2. Upload a new avatar
3. Verify upload succeeds
4. Verify avatar is visible on profile

**Test Logo Upload:**
1. Navigate to company profile page
2. Upload a new logo
3. Verify upload succeeds
4. Verify logo is visible on company profile

**Test Avatar Access:**
1. Navigate to directory
2. Verify user avatars are visible
3. Verify you cannot list all avatars in bucket

**Test Logo Access:**
1. Navigate to company directory
2. Verify company logos are visible
3. Verify you cannot list all logos in bucket

---

## ROLLBACK PROCEDURE

### **If File Operations Fail After Policy Changes:**

1. Navigate to Supabase Dashboard Storage section
2. Click on the affected bucket (avatars or logos)
3. Navigate to Policies tab
4. Click "New Policy"
5. Recreate the broad SELECT policy:

**For Avatars:**
```sql
CREATE POLICY "avatars_r_public_approved" ON storage.objects
FOR SELECT
TO anon, authenticated
USING (bucket_id = 'avatars');
```

**For Logos:**
```sql
CREATE POLICY "logos_r_public" ON storage.objects
FOR SELECT
TO anon, authenticated
USING (bucket_id = 'logos');
```

6. Save the policy
7. Test file operations again
8. If still failing, investigate other potential issues

---

## TEST CHECKLIST

### **Pre-Change Verification:**
- [ ] Document current bucket policies
- [ ] Identify risky broad SELECT policies
- [ ] Verify current file upload/download functionality
- [ ] Create rollback procedure

### **Post-Change Verification:**
- [ ] Verify avatars_r_public_approved policy is removed
- [ ] Verify logos_r_public policy is removed
- [ ] Test avatar upload functionality
- [ ] Test logo upload functionality
- [ ] Test avatar visibility in directory
- [ ] Test logo visibility in company directory
- [ ] Verify bucket listing is blocked for anon
- [ ] Verify bucket listing is blocked for authenticated
- [ ] Verify admin can still access all avatars
- [ ] Verify admin can still access all logos

---

## POLICY GOALS

### **For Public Display Images (avatars, logos):**
- ✅ Allow object retrieval by known object path when required
- ❌ Avoid bucket-wide object listing
- ✅ Keep upload/update/delete restricted to owner/admin logic
- ✅ Public-read by path is acceptable for display images
- ❌ Bucket enumeration should not expose metadata

### **For Private Files (resumes, offer letters, message attachments):**
- ✅ Keep buckets private (not public)
- ✅ Use signed URLs for private files where needed
- ✅ Restrict access to owner/admin/applicant/employer
- ❌ Do not make private buckets public to make UI work

---

## SECURITY IMPACT ASSESSMENT

### **Before Fix:**
- **Risk:** HIGH
- **Impact:** Bucket enumeration exposes all avatar and logo files
- **Data Exposure:** File metadata (names, paths, timestamps) potentially exposed
- **Information Disclosure:** User activity patterns could be inferred

### **After Fix:**
- **Risk:** LOW
- **Impact:** Object-specific access enforced via folder-based policies
- **Data Exposure:** Users can only access their own files (or admin can access all)
- **Information Disclosure:** No bucket enumeration possible

---

## MONITORING PLAN

### **Post-Change Monitoring (1 hour):**
- Monitor file upload success rate
- Monitor file download success rate
- Monitor error logs for storage operations
- Monitor user reports of file operation issues

### **Alert Thresholds:**
- File operation success rate < 95%
- Error rate increase > 25%
- User reports of file operation failures

### **Response Procedure:**
- If thresholds breached: Execute rollback procedure
- Investigate root cause of issues
- Implement fixes and re-deploy
- Monitor for additional issues

---

## APPROVAL STATUS

**Status:** ⏳ AWAITING HUMAN APPROVAL

**Required Approval:** ✅ YES - Manual Supabase dashboard intervention required

**Approval Criteria:**
- Review blast radius analysis in AUDIT_08_FIX_BLAST_RADIUS_PLAN.md
- Review security impact in AUDIT_06_RLS_PERMISSION_AUDIT.md
- Review gap details in AUDIT_07_DATABASE_GAP_REGISTER.md
- Approve or reject manual dashboard intervention

**Next Steps After Approval:**
1. If approved: Execute manual Supabase dashboard steps
2. If rejected: Document reason and defer fix
3. After execution: Complete test checklist
4. After testing: Verify security advisors no longer flag issue

---

## EVIDENCE

**SQL Query 1 - Bucket Information:**
```sql
select id, name, public, file_size_limit, allowed_mime_types
from storage.buckets
order by name;
```

**SQL Query 2 - Policy Information:**
```sql
select
  schemaname,
  tablename,
  policyname,
  roles,
  cmd,
  qual,
  with_check
from pg_policies
where schemaname = 'storage'
order by tablename, policyname;
```

**Query Results:** JSON output parsed into tables above

---

**Remediation Status:** RUNBOOK READY  
**Next Phase:** Await human approval for manual dashboard intervention  
**Constraint:** Do not proceed with P2/P3 until P0/P1 is clean