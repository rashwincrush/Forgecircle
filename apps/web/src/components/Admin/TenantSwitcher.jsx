import React, { useState, useEffect, useRef } from 'react';
import { ChevronDown, Building2, Check } from 'lucide-react';
import {
  getAppContext,
  getAllTenants,
  getMyTenantMemberships,
  setCurrentTenant,
} from '../../api/tenants';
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
  const [switching, setSwitching] = useState(false);
  const [switchError, setSwitchError] = useState(null);
  const dropdownRef = useRef(null);

  // Load accessible tenants
  useEffect(() => {
    let cancelled = false;
    async function loadTenants() {
      setLoading(true);
      try {
        // SSOT: authority comes from get_app_context (platform/tenant memberships), not profiles.role
        const ctx = await getAppContext();
        if (cancelled) return;
        const isPlatformAdmin = ctx?.is_platform_admin === true;

        let tenantList = [];
        if (isPlatformAdmin) {
          // Fetch all tenants
          tenantList = await getAllTenants();
        } else {
          // Fetch tenants the user has active memberships in (canonical tenant_role)
          const data = await getMyTenantMemberships();
          tenantList = (data || []).map((tm) => tm.tenants).filter(Boolean);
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

  // CIRCLE-814: Switch tenant by setting the tenant_id claim.
  // P1 fix (2026-08-02): Do NOT update UI state on failure. Show a clear error
  // and keep the user in their current tenant context. Only reload on success.
  async function handleSwitch(tenant) {
    setSwitching(true);
    setSwitchError(null);
    try {
      // The current_tenant_id() function reads from a session setting.
      // We set it via an RPC call that updates the JWT claim or session var.
      await setCurrentTenant(tenant.id);

      // Success — update UI state and reload to refresh all tenant-scoped data
      setCurrentTenantId(tenant.id);
      setCurrentTenantName(tenant.name);
      setOpen(false);
      if (onTenantChange) onTenantChange(tenant);
      // Reload to refresh all data with new tenant context
      window.location.reload();
    } catch (err) {
      // Failure — do NOT update UI state. Show a clear error so the user
      // knows they are still in their previous tenant context.
      logger.error('TenantSwitcher switch failed:', err);
      setSwitchError(`Failed to switch to ${tenant.name}. You are still in ${currentTenantName}.`);
      setOpen(false);
    } finally {
      setSwitching(false);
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
        disabled={switching}
        className="flex items-center gap-2 px-3 py-1.5 text-sm text-gray-700 hover:bg-gray-100 rounded-md transition-colors border border-gray-200 disabled:opacity-50"
      >
        <Building2 className="h-4 w-4 text-gray-400" />
        <span className="max-w-[160px] truncate">{switching ? 'Switching…' : currentTenantName}</span>
        {!switching && <ChevronDown className="h-3.5 w-3.5 text-gray-400" />}
      </button>

      {switchError && (
        <div
          role="alert"
          className="absolute right-0 mt-1 w-72 bg-red-50 border border-red-200 rounded-lg p-3 text-xs text-red-700 z-50 shadow-sm"
        >
          <div className="flex items-start gap-2">
            <span className="font-medium">Switch failed</span>
          </div>
          <p className="mt-1">{switchError}</p>
          <button
            onClick={() => setSwitchError(null)}
            className="mt-2 text-xs text-red-600 hover:text-red-800 font-medium"
          >
            Dismiss
          </button>
        </div>
      )}

      {open && !switching && (
        <div className="absolute right-0 mt-1 w-64 bg-white rounded-lg shadow-lg border border-gray-200 z-50 max-h-80 overflow-y-auto">
          <div className="px-3 py-2 text-xs font-semibold text-gray-500 uppercase tracking-wide border-b border-gray-100">
            Switch Institution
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
