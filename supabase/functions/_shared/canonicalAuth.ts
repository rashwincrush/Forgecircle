// Canonical authorization helpers for Supabase Edge Functions.
// Replaces direct reads of profiles.role / profiles.is_admin with the
// forge.get_app_context() RPC exposed by the forge schema.

export interface AppContext {
  authenticated: boolean;
  user_id?: string;
  active_tenant_id?: string;
  platform_roles?: Array<{ role: string; is_active: boolean }>;
  tenant_roles?: Array<{ tenant_id: string; role: string; is_default: boolean; is_active: boolean }>;
  permissions?: string[];
  entitlements?: Array<{ package_key: string; tenant_id: string; expires_at: string | null }>;
}

/**
 * Fetch the canonical app context for the current request.
 * The calling supabase client must carry the user's JWT so auth.uid()
 * resolves inside the SECURITY DEFINER function.
 */
export async function getAppContext(supabaseClient: any): Promise<AppContext | null> {
  try {
    const { data, error } = await supabaseClient.rpc('get_app_context');
    if (error) {
      console.warn('[canonicalAuth] get_app_context error:', error.message);
      return null;
    }
    return (data as AppContext) || null;
  } catch (err) {
    console.warn('[canonicalAuth] get_app_context exception:', err);
    return null;
  }
}

/**
 * Check a single canonical permission.
 */
export function hasPermission(ctx: AppContext | null, permission: string): boolean {
  if (!ctx?.permissions || ctx.permissions.length === 0) return false;
  return ctx.permissions.includes(permission);
}

/**
 * Check any of the provided canonical permissions.
 */
export function hasAnyPermission(ctx: AppContext | null, permissions: string[]): boolean {
  if (!ctx?.permissions || ctx.permissions.length === 0) return false;
  return permissions.some((p) => ctx.permissions!.includes(p));
}

/**
 * Check all of the provided canonical permissions.
 */
export function hasAllPermissions(ctx: AppContext | null, permissions: string[]): boolean {
  if (!ctx?.permissions || ctx.permissions.length === 0) return false;
  return permissions.every((p) => ctx.permissions!.includes(p));
}

/**
 * Return the active tenant role from the app context, preferring the
 * membership for the active tenant, then the default membership.
 */
export function getEffectiveTenantRole(ctx: AppContext | null): string | null {
  if (!ctx?.tenant_roles || ctx.tenant_roles.length === 0) return null;
  const active = ctx.tenant_roles
    .filter((m) => m.is_active)
    .find((m) => m.tenant_id === ctx.active_tenant_id);
  const defaulted = ctx.tenant_roles.filter((m) => m.is_active).find((m) => m.is_default);
  return active?.role || defaulted?.role || ctx.tenant_roles[0]?.role || null;
}

/**
 * Return the active platform role from the app context.
 */
export function getEffectivePlatformRole(ctx: AppContext | null): string | null {
  if (!ctx?.platform_roles || ctx.platform_roles.length === 0) return null;
  return ctx.platform_roles.find((m) => m.is_active)?.role || ctx.platform_roles[0]?.role || null;
}

/**
 * Common canonical permission constants used across Edge Functions.
 */
export const PERMISSIONS = {
  platform: {
    tenants: 'platform.tenants.manage',
    users: 'platform.users.invite',
    entitlements: 'platform.entitlements.manage',
    packages: 'platform.packages.manage',
    storageBackup: 'platform.storage.backup',
    securityAlert: 'platform.security.alert',
    support: 'platform.support.access',
    roleplaySwap: 'platform.roleplay.swap',
    emailSend: 'platform.email.send',
    emailTemplated: 'platform.email.send_templated',
    smtpConfigure: 'platform.smtp.configure',
  },
  tenant: {
    members: 'tenant.members.manage',
    settings: 'tenant.settings.manage',
    content: 'tenant.content.moderate',
    jobsManage: 'jobs.manage',
    jobsPost: 'jobs.post',
    jobsView: 'jobs.view',
    jobsApply: 'jobs.apply',
    jobApplicationsView: 'job_applications.view',
    placements: 'tenant.placement.manage',
    companyCrm: 'company.crm.manage',
    companyProfile: 'company.profile.manage',
    eventsAccess: 'events.access',
    eventsCreate: 'events.create',
    groupsAccess: 'groups.access',
    messaging: 'messaging.send',
    mentorship: 'mentorship.manage',
    mentorshipRequest: 'mentorship.request',
    directory: 'directory.alumni.view',
    news: 'news.access',
    adminConsole: 'admin.console.access',
  },
} as const;

/**
 * Ask the backend whether the current user may assign a tenant role.
 * Prefer this over client-side role string comparison.
 */
export async function canAssignTenantRole(supabaseClient: any, tenantId: string, targetRole: string): Promise<boolean> {
  try {
    const { data, error } = await supabaseClient.rpc('can_assign_tenant_role', {
      p_tenant_id: tenantId,
      p_target_role: targetRole,
    });
    if (error) {
      console.warn('[canonicalAuth] can_assign_tenant_role error:', error.message);
      return false;
    }
    return !!data;
  } catch (err) {
    console.warn('[canonicalAuth] can_assign_tenant_role exception:', err);
    return false;
  }
}

/**
 * Ask the backend whether the current user may manage a platform role.
 */
export async function canManagePlatformRole(supabaseClient: any, targetRole: string): Promise<boolean> {
  try {
    const { data, error } = await supabaseClient.rpc('can_manage_platform_role', {
      p_target_role: targetRole,
    });
    if (error) {
      console.warn('[canonicalAuth] can_manage_platform_role error:', error.message);
      return false;
    }
    return !!data;
  } catch (err) {
    console.warn('[canonicalAuth] can_manage_platform_role exception:', err);
    return false;
  }
}
