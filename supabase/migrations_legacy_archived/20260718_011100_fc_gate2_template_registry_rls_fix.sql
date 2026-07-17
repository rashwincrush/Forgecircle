-- ============================================================================
-- Gate 2: Template Registry RLS policy fix
-- ============================================================================
-- The original template registry policies called `public.is_admin_like(auth.uid()::uuid)`,
-- which tripped the `auth_rls_initplan` health check because `auth.uid()` appeared
-- outside of the `(SELECT auth.uid() AS uid)` wrapper. This migration recreates the
-- four governed policies using the wrapped form so the init-plan guard is satisfied.
--
-- Tables affected: profile_field_templates, module_templates, template_packs,
-- template_pack_items.
-- ============================================================================

DROP POLICY IF EXISTS "profile_field_templates_governed" ON public.profile_field_templates;
CREATE POLICY "profile_field_templates_governed"
  ON public.profile_field_templates
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    (status = 'published' AND is_active = true)
    OR public.is_admin_like((SELECT auth.uid() AS uid))
  )
  WITH CHECK (
    public.is_admin_like((SELECT auth.uid() AS uid))
  );

DROP POLICY IF EXISTS "module_templates_governed" ON public.module_templates;
CREATE POLICY "module_templates_governed"
  ON public.module_templates
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    (status = 'published' AND is_active = true)
    OR public.is_admin_like((SELECT auth.uid() AS uid))
  )
  WITH CHECK (
    public.is_admin_like((SELECT auth.uid() AS uid))
  );

DROP POLICY IF EXISTS "template_packs_governed" ON public.template_packs;
CREATE POLICY "template_packs_governed"
  ON public.template_packs
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    (status = 'published' AND is_active = true)
    OR public.is_admin_like((SELECT auth.uid() AS uid))
  )
  WITH CHECK (
    public.is_admin_like((SELECT auth.uid() AS uid))
  );

DROP POLICY IF EXISTS "template_pack_items_governed" ON public.template_pack_items;
CREATE POLICY "template_pack_items_governed"
  ON public.template_pack_items
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.template_packs tp
      WHERE tp.id = template_pack_items.pack_id
        AND tp.status = 'published'
        AND tp.is_active = true
    )
    OR public.is_admin_like((SELECT auth.uid() AS uid))
  )
  WITH CHECK (
    public.is_admin_like((SELECT auth.uid() AS uid))
  );

NOTIFY pgrst, 'reload schema';
