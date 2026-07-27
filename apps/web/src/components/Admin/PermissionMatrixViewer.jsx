import React, { useState, useMemo, useEffect } from 'react';
import { Check, Minus, Search, Shield, Lock } from 'lucide-react';
import { BASE_PERMISSIONS } from '../../utils/authUtils';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';

/* ------------------------------------------------------------------ */
/*  PermissionMatrixViewer — TS-ADM-08 / CIRCLE-676-678                */
/*  READ-ONLY matrix of all permissions across all roles.              */
/*  No editing, no toggles, no save buttons.                           */
/*  Restricted to platform_owner (gated by parent + RPC check).        */
/*  Data source: permission_catalog + role_catalog (canonical).        */
/*  Falls back to BASE_PERMISSIONS if RPC unavailable.                 */
/* ------------------------------------------------------------------ */

const FALLBACK_ROLES = [
  'alumni',
  'student',
  'employer',
  'placement_officer',
  'admin',
  'super_admin',
];

export default function PermissionMatrixViewer() {
  const [search, setSearch] = useState('');
  const [catalogRoles, setCatalogRoles] = useState([]);
  const [catalogPermissions, setCatalogPermissions] = useState([]);
  const [rolePermMap, setRolePermMap] = useState({});
  const [isPlatformOwner, setIsPlatformOwner] = useState(false);
  const [loading, setLoading] = useState(true);

  // ─── Fetch canonical catalogs from DB (CIRCLE-677) ───────────────────
  useEffect(() => {
    let cancelled = false;
    async function loadCatalogs() {
      setLoading(true);
      try {
        // Get app context to check platform_owner (CIRCLE-678)
        const { data: ctx } = await supabase.schema('public').rpc('get_app_context');
        if (cancelled) return;
        const isOwner = ctx?.is_platform_owner === true;
        setIsPlatformOwner(isOwner);

        // Fetch role_catalog (tenant roles only for the matrix)
        const { data: roles } = await supabase
          .schema('public')
          .from('role_catalog')
          .select('name,display_name,layer,priority')
          .eq('is_tenant_role', true)
          .order('priority', { ascending: true });
        if (cancelled) return;
        const roleList = (roles || []).map((r) => r.name);
        setCatalogRoles(roleList.length > 0 ? roleList : FALLBACK_ROLES);

        // Fetch permission_catalog
        const { data: perms } = await supabase
          .schema('public')
          .from('permission_catalog')
          .select('name,category')
          .order('name', { ascending: true });
        if (cancelled) return;
        const permList = (perms || []).map((p) => p.name);
        setCatalogPermissions(permList);

        // Fetch role-permission mapping from role_permissions table if it exists
        // Falls back to BASE_PERMISSIONS for the matrix cells
        const { data: rolePerms } = await supabase
          .schema('public')
          .from('role_permissions')
          .select('role,permission')
          .eq('is_active', true);
        if (cancelled) return;
        if (rolePerms && rolePerms.length > 0) {
          const map = {};
          rolePerms.forEach((rp) => {
            if (!map[rp.role]) map[rp.role] = new Set();
            map[rp.role].add(rp.permission);
          });
          setRolePermMap(map);
        } else {
          // Fallback to BASE_PERMISSIONS
          const map = {};
          Object.keys(BASE_PERMISSIONS).forEach((role) => {
            map[role] = new Set(BASE_PERMISSIONS[role] || []);
          });
          setRolePermMap(map);
        }
      } catch (err) {
        logger.error('PermissionMatrixViewer load error:', err);
        setCatalogRoles(FALLBACK_ROLES);
        const map = {};
        Object.keys(BASE_PERMISSIONS).forEach((role) => {
          map[role] = new Set(BASE_PERMISSIONS[role] || []);
        });
        setRolePermMap(map);
      } finally {
        if (!cancelled) setLoading(false);
      }
    }
    loadCatalogs();
    return () => {
      cancelled = true;
    };
  }, []);

  const ALL_ROLES = catalogRoles.length > 0 ? catalogRoles : FALLBACK_ROLES;

  const [visibleRoles, setVisibleRoles] = useState(
    Object.fromEntries(ALL_ROLES.map((r) => [r, true]))
  );

  // Keep visibleRoles in sync when catalog loads
  useEffect(() => {
    setVisibleRoles(Object.fromEntries(ALL_ROLES.map((r) => [r, true])));
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [catalogRoles.join(',')]);

  // ─── Build the full list of unique permissions ────────────────────────
  const allPermissions = useMemo(() => {
    if (catalogPermissions.length > 0) return catalogPermissions;
    const permSet = new Set();
    Object.values(BASE_PERMISSIONS).forEach((perms) => {
      perms.forEach((p) => permSet.add(p));
    });
    return Array.from(permSet).sort();
  }, [catalogPermissions]);

  // ─── Build a lookup: permission → { role: boolean } ───────────────────
  const permissionMatrix = useMemo(() => {
    const matrix = {};
    allPermissions.forEach((perm) => {
      matrix[perm] = {};
      ALL_ROLES.forEach((role) => {
        const rolePerms = rolePermMap[role];
        matrix[perm][role] = rolePerms ? rolePerms.has(perm) : false;
      });
    });
    return matrix;
  }, [allPermissions, ALL_ROLES, rolePermMap]);

  // ─── Filter permissions by search text ────────────────────────────────
  const filteredPermissions = useMemo(() => {
    if (!search.trim()) return allPermissions;
    const q = search.toLowerCase();
    return allPermissions.filter((p) => p.toLowerCase().includes(q));
  }, [allPermissions, search]);

  // ─── Active (visible) roles ───────────────────────────────────────────
  const activeRoles = useMemo(
    () => ALL_ROLES.filter((r) => visibleRoles[r]),
    [ALL_ROLES, visibleRoles]
  );

  // ─── Per-role permission counts (for summary row) ─────────────────────
  const roleCounts = useMemo(() => {
    const counts = {};
    ALL_ROLES.forEach((role) => {
      counts[role] = rolePermMap[role] ? rolePermMap[role].size : 0;
    });
    return counts;
  }, [ALL_ROLES, rolePermMap]);

  const toggleRole = (role) => {
    setVisibleRoles((prev) => ({ ...prev, [role]: !prev[role] }));
  };

  if (loading) {
    return (
      <div className="flex items-center justify-center py-12 text-gray-500">
        <div className="animate-spin rounded-full h-6 w-6 border-b-2 border-purple-600 mr-3" />
        Loading permission matrix…
      </div>
    );
  }

  return (
    <div className="space-y-4">
      {/* Header */}
      <div className="bg-white p-5 rounded-lg shadow-md border border-gray-200">
        <div className="flex items-center">
          <div className="p-2.5 bg-purple-100 rounded-full mr-3">
            <Shield className="h-6 w-6 text-purple-600" />
          </div>
          <div>
            <h3 className="text-xl font-bold text-gray-800">
              Permission Matrix
            </h3>
            <p className="text-sm text-gray-600 mt-0.5">
              Read-only view of all permissions across all roles.{' '}
              <span className="font-medium text-gray-500">
                {allPermissions.length} permissions · {ALL_ROLES.length} roles
              </span>
            </p>
          </div>
          {/* CIRCLE-678: platform_owner gate indicator */}
          {!isPlatformOwner && (
            <div className="ml-auto flex items-center gap-1.5 text-xs text-amber-700 bg-amber-50 px-2.5 py-1 rounded-full border border-amber-200">
              <Lock className="h-3.5 w-3.5" />
              View-only · editing requires platform_owner
            </div>
          )}
          {isPlatformOwner && (
            <div className="ml-auto flex items-center gap-1.5 text-xs text-green-700 bg-green-50 px-2.5 py-1 rounded-full border border-green-200">
              <Shield className="h-3.5 w-3.5" />
              platform_owner session
            </div>
          )}
        </div>
      </div>

      {/* Controls: search + role filter */}
      <div className="bg-white rounded-lg shadow-md border border-gray-200 p-4 space-y-3">
        {/* Search box */}
        <div className="flex items-center gap-3">
          <div className="relative flex-1 max-w-sm">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-gray-400" />
            <input
              type="text"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search permissions..."
              className="w-full pl-9 pr-3 py-1.5 text-sm border border-gray-300 rounded-md focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
            />
          </div>
          <div className="ml-auto text-sm text-gray-400">
            {filteredPermissions.length} of {allPermissions.length} permissions
          </div>
        </div>

        {/* Role filter checkboxes */}
        <div className="flex flex-wrap items-center gap-3">
          <span className="text-sm font-medium text-gray-600">Roles:</span>
          {ALL_ROLES.map((role) => (
            <label
              key={role}
              className="inline-flex items-center gap-1.5 cursor-pointer select-none"
            >
              <input
                type="checkbox"
                checked={visibleRoles[role]}
                onChange={() => toggleRole(role)}
                className="h-4 w-4 rounded border-gray-300 text-blue-600 focus:ring-blue-500"
              />
              <span className="text-sm text-gray-700 capitalize">
                {role.replace(/_/g, ' ')}
              </span>
            </label>
          ))}
        </div>
      </div>

      {/* Matrix table */}
      <div className="bg-white rounded-lg shadow-md border border-gray-200 overflow-hidden">
        <div className="overflow-x-auto">
          <table className="min-w-full divide-y divide-gray-200">
            <thead className="bg-gray-50">
              <tr>
                <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider sticky left-0 bg-gray-50 z-10">
                  Permission
                </th>
                {activeRoles.map((role) => (
                  <th
                    key={role}
                    className="px-4 py-3 text-center text-xs font-medium text-gray-500 uppercase tracking-wider whitespace-nowrap"
                  >
                    {role.replace(/_/g, ' ')}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody className="bg-white divide-y divide-gray-200">
              {filteredPermissions.length === 0 ? (
                <tr>
                  <td
                    colSpan={activeRoles.length + 1}
                    className="px-6 py-12 text-center text-gray-400"
                  >
                    No permissions match &quot;{search}&quot;.
                  </td>
                </tr>
              ) : (
                filteredPermissions.map((perm) => (
                  <tr
                    key={perm}
                    className="hover:bg-gray-50 transition-colors"
                  >
                    <td className="px-6 py-2.5 whitespace-nowrap text-sm font-medium text-gray-900 sticky left-0 bg-white z-10">
                      <code className="text-sm">{perm}</code>
                    </td>
                    {activeRoles.map((role) => {
                      const hasPerm = permissionMatrix[perm]?.[role];
                      return (
                        <td
                          key={role}
                          className="px-4 py-2.5 text-center"
                        >
                          {hasPerm ? (
                            <Check className="h-4 w-4 text-green-600 mx-auto" />
                          ) : (
                            <Minus className="h-4 w-4 text-gray-300 mx-auto" />
                          )}
                        </td>
                      );
                    })}
                  </tr>
                ))
              )}
            </tbody>
            {/* Summary row */}
            {activeRoles.length > 0 && (
              <tfoot className="bg-gray-50 border-t-2 border-gray-200">
                <tr>
                  <td className="px-6 py-3 text-sm font-semibold text-gray-700 sticky left-0 bg-gray-50 z-10">
                    Permissions per role
                  </td>
                  {activeRoles.map((role) => (
                    <td
                      key={role}
                      className="px-4 py-3 text-center text-sm font-semibold text-gray-700"
                    >
                      {roleCounts[role]}
                    </td>
                  ))}
                </tr>
              </tfoot>
            )}
          </table>
        </div>
      </div>

      {/* Legend */}
      <div className="flex items-center gap-6 text-sm text-gray-500">
        <div className="flex items-center gap-1.5">
          <Check className="h-4 w-4 text-green-600" />
          <span>Role has permission</span>
        </div>
        <div className="flex items-center gap-1.5">
          <Minus className="h-4 w-4 text-gray-300" />
          <span>Role does not have permission</span>
        </div>
      </div>
    </div>
  );
}
