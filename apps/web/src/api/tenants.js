import { supabase } from '../utils/supabase';

export async function getAppContext() {
  const { data, error } = await supabase.rpc('get_app_context');
  if (error) throw error;
  return data;
}

export async function getAllTenants() {
  const { data, error } = await supabase
    .from('tenants')
    .select('id, name, status')
    .order('name');
  if (error) throw error;
  return data || [];
}

export async function getMyTenantMemberships() {
  const { data, error } = await supabase
    .from('tenant_memberships')
    .select('tenant_id, tenant_role, tenants(id, name, status)')
    .eq('is_active', true);
  if (error) throw error;
  return data || [];
}

export async function setCurrentTenant(tenantId) {
  const { error } = await supabase.rpc('set_current_tenant', { p_tenant_id: tenantId });
  if (error) throw error;
}

export async function getProfileByEmail(email) {
  const { data, error } = await supabase
    .from('profiles')
    .select('id, email, full_name')
    .eq('email', email.trim())
    .single();
  if (error) throw error;
  return data;
}

export async function getTenants() {
  const { data, error } = await supabase
    .from('tenants')
    .select('id, name, slug, status, created_at, updated_at, settings')
    .order('created_at', { ascending: true });
  if (error) throw error;
  return (data || []).map(t => ({ ...t, display_name: t.name, name: t.name }));
}

export async function getTenantMemberships() {
  const { data, error } = await supabase
    .from('tenant_memberships')
    .select('id, tenant_id, user_id, tenant_role, created_at')
    .order('created_at', { ascending: true });
  if (error) throw error;
  // Fetch profiles separately to avoid FK schema cache issues
  if (data && data.length > 0) {
    const userIds = [...new Set(data.map(m => m.user_id))];
    const { data: profiles, error: profErr } = await supabase
      .from('profiles')
      .select('id, full_name')
      .in('id', userIds);
    if (!profErr && profiles) {
      const profMap = new Map(profiles.map(p => [p.id, p]));
      data.forEach(m => { m.profiles = profMap.get(m.user_id) || null; });
    }
  }
  return data || [];
}

export async function getTenantMembershipsForUserIds(userIds) {
  const { data, error } = await supabase
    .from('tenant_memberships')
    .select('id, user_id, tenant_id, role:tenant_role, tenants(name, slug)')
    .in('user_id', userIds);
  if (error) throw error;
  return data || [];
}

export async function assignPlatformRole(targetUserId, newRole) {
  const { error } = await supabase.rpc('assign_platform_role', {
    p_target_user_id: targetUserId,
    p_new_role: newRole,
  });
  if (error) throw error;
}

export async function getTenantEntitlements() {
  const { data, error } = await supabase
    .from('tenant_entitlements')
    .select('id, tenant_id, status, billing_cycle, packages:packages!tenant_entitlements_package_id_fkey(package_key, display_name)')
    .order('created_at', { ascending: true });
  if (error) throw error;
  return data || [];
}

export async function updateTenant(tenantId, formData) {
  const { error } = await supabase.rpc('update_tenant', {
    p_tenant_id: tenantId,
    p_name: formData.name,
    p_plan: formData.plan,
    p_primary_color: formData.primary_color,
    p_domain: formData.domain,
    p_logo_url: formData.logo_url,
    p_is_active: formData.is_active,
  });
  if (error) throw error;
}

export async function createTenant(formData) {
  const { error } = await supabase.rpc('create_tenant', {
    p_slug: formData.slug,
    p_name: formData.name,
    p_plan: formData.plan,
    p_primary_color: formData.primary_color,
    p_domain: formData.domain,
    p_logo_url: formData.logo_url,
    p_settings: formData.settings ?? {},
  });
  if (error) throw error;
}

export async function addTenantMember(tenantId, userId, role) {
  const { error } = await supabase.rpc('add_tenant_member', {
    p_tenant_id: tenantId,
    p_user_id: userId,
    p_tenant_role: role,
  });
  if (error) throw error;
}

export async function removeTenantMember(tenantId, userId) {
  const { error } = await supabase.rpc('remove_tenant_member', {
    p_tenant_id: tenantId,
    p_user_id: userId,
  });
  if (error) throw error;
}

export async function getTenantSecondLocale(tenantId) {
  const { data, error } = await supabase.rpc('get_tenant_second_locale', {
    p_tenant_id: tenantId,
  });
  if (error) throw error;
  return data;
}

export async function getTenantLanguageEntitlements(tenantId) {
  const { data, error } = await supabase
    .from('tenant_entitlements')
    .select(`
      id,
      status,
      is_addon,
      package_id,
      packages:package_id (
        id,
        package_key,
        metadata
      )
    `)
    .eq('tenant_id', tenantId)
    .eq('status', 'active')
    .eq('is_addon', true);
  if (error) throw error;
  return data || [];
}

export async function setTenantSecondLocale(locale) {
  const { error } = await supabase.rpc('set_tenant_second_locale', {
    p_locale: locale,
  });
  if (error) throw error;
}
