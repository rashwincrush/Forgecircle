import React, { useState, useEffect, useRef } from 'react';
import { ChevronDown, Building2, Check } from 'lucide-react';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';

/* ------------------------------------------------------------------ */
/*  TenantSwitcher — CIRCLE-811-814                                    */
/*  Dropdown for platform roles and cross-tenant employers to switch   */
/*  the active tenant context. Calls set_config('app.current_tenant')  */
/*  via the current_tenant_id() mechanism.                             */
/* ------------------------------------------------------------------ */

export default function TenantSwitcher({ onTenantChange }) {
  const [tenants, setTenants] = useState([]);
  const [currentTenantId, setCurrentTenantId] = useState(null);
  const [currentTenantName, setCurrentTenantName] = useState('');
  const [open, setOpen] = useState(false);
  const [loading, setLoading] = useState(true);
  const dropdownRef = useRef(null);

  // Load accessible tenants
  useEffect(() => {
    let cancelled = false;
    async function loadTenants() {
      setLoading(true);
      try {
        // SSOT: authority comes from get_app_context (platform/tenant memberships), not profiles.role
        const { data: ctx } = await supabase.rpc('get_app_context');
        if (cancelled) return;
        const isPlatformAdmin = ctx?.is_platform_admin === true;

        let tenantList = [];
        if (isPlatformAdmin) {
          // Fetch all tenants
          const { data, error } = await supabase
            .from('tenants')
            .select('id, name, status')
            .order('name');
          if (!error && data) {
            tenantList = data;
          }
        } else {
          // Fetch tenants the user has active memberships in (canonical tenant_role)
          const { data, error } = await supabase
            .from('tenant_memberships')
            .select(
              'tenant_id, tenant_role, tenants(id, name, status)'
            )
            .eq('is_active', true);
          if (!error && data) {
            tenantList = data.map((tm) => tm.tenants).filter(Boolean);
          }
        }

        if (cancelled) return;
        setTenants(tenantList);
        setCurrentTenantId(ctx?.tenant_id || null);
        setCurrentTenantName(ctx?.tenant_name || 'Select tenant');
      } catch (err) {
        logger.error('TenantSwitcher load error:', err);
      } finally {
        if (!cancelled) setLoading(false);
      }
    }
    loadTenants();
    return () => {
      cancelled = true;
    };
  }, []);

  // Close dropdown on outside click
  useEffect(() => {
    function handleClickOutside(e) {
      if (dropdownRef.current && !dropdownRef.current.contains(e.target)) {
        setOpen(false);
      }
    }
    document.addEventListener('mousedown', handleClickOutside);
    return () => document.removeEventListener('mousedown', handleClickOutside);
  }, []);

  // CIRCLE-814: Switch tenant by setting the tenant_id claim
  async function handleSwitch(tenant) {
    try {
      // The current_tenant_id() function reads from a session setting.
      // We set it via an RPC call that updates the JWT claim or session var.
      // This requires a set_current_tenant() RPC (or similar mechanism).
      const { error } = await supabase.rpc('set_current_tenant', {
        p_tenant_id: tenant.id,
      });
      if (error) {
        // Fallback: use local state and reload
        logger.warn('TenantSwitcher: set_current_tenant RPC not available:', error);
      }
      setCurrentTenantId(tenant.id);
      setCurrentTenantName(tenant.name);
      setOpen(false);
      if (onTenantChange) onTenantChange(tenant);
      // Reload to refresh all data with new tenant context
      window.location.reload();
    } catch (err) {
      logger.error('TenantSwitcher switch error:', err);
    }
  }

  if (loading) {
    return (
      <div className="flex items-center gap-2 text-sm text-gray-500 px-3 py-1.5">
        <Building2 className="h-4 w-4" />
        Loading…
      </div>
    );
  }

  if (tenants.length === 0) {
    return null; // Don't show switcher if user has no tenants
  }

  if (tenants.length === 1) {
    // Single tenant — just show the name, no dropdown
    return (
      <div className="flex items-center gap-2 text-sm text-gray-700 px-3 py-1.5">
        <Building2 className="h-4 w-4 text-gray-400" />
        {tenants[0].name}
      </div>
    );
  }

  return (
    <div ref={dropdownRef} className="relative">
      <button
        onClick={() => setOpen(!open)}
        className="flex items-center gap-2 px-3 py-1.5 text-sm text-gray-700 hover:bg-gray-100 rounded-md transition-colors border border-gray-200"
      >
        <Building2 className="h-4 w-4 text-gray-400" />
        <span className="max-w-[160px] truncate">{currentTenantName}</span>
        <ChevronDown className="h-3.5 w-3.5 text-gray-400" />
      </button>

      {open && (
        <div className="absolute right-0 mt-1 w-64 bg-white rounded-lg shadow-lg border border-gray-200 z-50 max-h-80 overflow-y-auto">
          <div className="px-3 py-2 text-xs font-semibold text-gray-500 uppercase tracking-wide border-b border-gray-100">
            Switch Tenant
          </div>
          {tenants.map((tenant) => (
            <button
              key={tenant.id}
              onClick={() => handleSwitch(tenant)}
              className="w-full flex items-center justify-between px-3 py-2 text-sm text-gray-700 hover:bg-gray-50 transition-colors"
            >
              <div className="flex items-center gap-2 min-w-0">
                <Building2 className="h-4 w-4 text-gray-400 flex-shrink-0" />
                <div className="min-w-0">
                  <div className="truncate font-medium">{tenant.name}</div>
                  {tenant.status && (
                    <div className="text-xs text-gray-400 capitalize">
                      {tenant.status}
                    </div>
                  )}
                </div>
              </div>
              {tenant.id === currentTenantId && (
                <Check className="h-4 w-4 text-green-600 flex-shrink-0" />
              )}
            </button>
          ))}
        </div>
      )}
    </div>
  );
}
