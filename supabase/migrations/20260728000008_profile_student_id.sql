-- Profile completion form expects a student_id field for student role.
ALTER TABLE public.profiles
    ADD COLUMN IF NOT EXISTS student_id text;
