-- ============================================================================
-- Migration: notification_type_registry
-- Created: 2026-08-03
-- Purpose: Single source of truth for all notification types, their module,
--          category, severity, bell-worthiness, channel templates, and
--          default routing. Eliminates the 3-vocabulary split (frontend 59,
--          DB enum 30, free-text 45) and makes adding a notification type
--          a single-row INSERT instead of editing 3+ places.
-- ============================================================================

-- ============================================================================
-- 1. CREATE notification_type_registry TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.notification_type_registry (
  type              TEXT PRIMARY KEY,
  module            public.notification_module   NOT NULL DEFAULT 'system',
  category          public.notification_category NOT NULL DEFAULT 'admin_system',
  display_name      TEXT NOT NULL,
  description       TEXT,
  severity          public.notification_severity  NOT NULL DEFAULT 'P2_medium',
  audience          public.notification_audience_enum  NOT NULL DEFAULT 'user',

  -- Bell configuration
  is_bell_worthy    BOOLEAN NOT NULL DEFAULT true,
  is_bell_visible   BOOLEAN NOT NULL DEFAULT true,
  default_link      TEXT,

  -- Channel templates (NULL = do not send via that channel)
  email_template_key     TEXT,
  push_title_template    TEXT,
  push_body_template     TEXT,
  whatsapp_template_key  TEXT,
  telegram_template      TEXT,

  -- Default channels for this type
  default_channels  TEXT[] NOT NULL DEFAULT ARRAY['in_app']::text[],

  -- Frontend metadata
  frontend_severity  TEXT,   -- 'critical' | 'warning' | 'info' | 'success'
  toast_worthy       BOOLEAN NOT NULL DEFAULT false,
  action_required    BOOLEAN NOT NULL DEFAULT false,

  is_active          BOOLEAN NOT NULL DEFAULT true,
  created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============================================================================
-- 2. INDEXES
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_ntr_module
  ON public.notification_type_registry (module);

CREATE INDEX IF NOT EXISTS idx_ntr_category
  ON public.notification_type_registry (category);

CREATE INDEX IF NOT EXISTS idx_ntr_active
  ON public.notification_type_registry (is_active);

CREATE INDEX IF NOT EXISTS idx_ntr_email_template
  ON public.notification_type_registry (email_template_key)
  WHERE email_template_key IS NOT NULL;

-- ============================================================================
-- 3. UPDATED_AT TRIGGER
-- ============================================================================
DROP TRIGGER IF EXISTS update_ntr_updated_at ON public.notification_type_registry;

CREATE TRIGGER update_ntr_updated_at
  BEFORE UPDATE ON public.notification_type_registry
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- 4. RLS
-- ============================================================================
ALTER TABLE public.notification_type_registry ENABLE ROW LEVEL SECURITY;

-- All authenticated users can read the registry (frontend needs it for
-- canonical type list, link derivation, and severity mapping)
DROP POLICY IF EXISTS ntr_read_all ON public.notification_type_registry;
CREATE POLICY ntr_read_all ON public.notification_type_registry
  FOR SELECT TO authenticated
  USING (is_active = true);

-- Only admins can modify the registry
DROP POLICY IF EXISTS ntr_write_admin ON public.notification_type_registry;
CREATE POLICY ntr_write_admin ON public.notification_type_registry
  FOR ALL TO authenticated
  USING (public.is_admin_like(auth.uid()))
  WITH CHECK (public.is_admin_like(auth.uid()));

-- ============================================================================
-- 5. COMMENTS
-- ============================================================================
COMMENT ON TABLE public.notification_type_registry IS
  'Canonical source of truth for every notification type in ForgeCircle. Each row defines the module, category, severity, bell-worthiness, channel templates, and default routing for one notification type. The dispatch_notification() function reads this table to validate and route notifications.';
COMMENT ON COLUMN public.notification_type_registry.type IS
  'The notification type string. Must match a value in the chk_notifications_type CHECK constraint on the notifications table.';
COMMENT ON COLUMN public.notification_type_registry.email_template_key IS
  'FK to email_templates.template_key. When set, dispatch_notification() will auto-enqueue an email for this type.';
COMMENT ON COLUMN public.notification_type_registry.is_bell_worthy IS
  'Whether this notification type should appear in the notification bell. Replaces the public_legacy.is_bell_worthy() function.';
COMMENT ON COLUMN public.notification_type_registry.default_channels IS
  'Array of channels to dispatch to by default: in_app, email, push, whatsapp, telegram.';
