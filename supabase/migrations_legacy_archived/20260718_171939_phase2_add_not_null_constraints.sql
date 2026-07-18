ALTER TABLE public.mentorship_sessions ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.job_applications ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_posts ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.messages ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.notification_preferences ALTER COLUMN tenant_id SET NOT NULL;
