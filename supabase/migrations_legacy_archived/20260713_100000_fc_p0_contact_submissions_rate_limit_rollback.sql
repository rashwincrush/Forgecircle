-- ============================================================================
-- Rollback for: 20260713_100000_fc_p0_contact_submissions_rate_limit
-- Purpose: Revert the rate-limit trigger, function, constraints, and indexes
--          added by the forward migration.
-- Notes:
--   - This does NOT delete ip_address data already stored in existing rows
--     unless DROP COLUMN is uncommented. The column drop is included but
--     guarded behind a comment so you can choose whether to remove the data.
--   - Order matters: drop trigger before function, drop constraints last.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Step 1: Drop the BEFORE INSERT rate-limit trigger
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_contact_submission_rate_limit ON public.contact_submissions;

-- ----------------------------------------------------------------------------
-- Step 2: Drop the rate-limit function
-- ----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS public.check_contact_submission_rate_limit();

-- ----------------------------------------------------------------------------
-- Step 3: Drop the email format CHECK constraint
-- ----------------------------------------------------------------------------
ALTER TABLE public.contact_submissions
  DROP CONSTRAINT IF EXISTS chk_contact_submissions_email_format;

-- ----------------------------------------------------------------------------
-- Step 4: Drop the message length CHECK constraint
-- ----------------------------------------------------------------------------
ALTER TABLE public.contact_submissions
  DROP CONSTRAINT IF EXISTS chk_contact_submissions_message_length;

-- ----------------------------------------------------------------------------
-- Step 5: Drop the supporting indexes added by the forward migration
-- ----------------------------------------------------------------------------
DROP INDEX IF EXISTS public.idx_contact_submissions_ip_created;
DROP INDEX IF EXISTS public.idx_contact_submissions_email_created;

-- ----------------------------------------------------------------------------
-- Step 6: Drop the ip_address column
-- Uncomment the block below ONLY if you also want to remove stored IP data.
-- Leaving the column in place is safer if any downstream code references it.
-- ----------------------------------------------------------------------------
-- ALTER TABLE public.contact_submissions
--   DROP COLUMN IF EXISTS ip_address;

-- End of rollback
