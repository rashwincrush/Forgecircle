import React, { useState, useMemo } from 'react';
import { Check, Minus, Search, Shield } from 'lucide-react';
import { BASE_PERMISSIONS } from '../../contexts/AuthContext';

/* ------------------------------------------------------------------ */
/*  PermissionMatrixViewer — TS-ADM-08                                 */
/*  READ-ONLY matrix of all permissions across all roles.              */
/*  No editing, no toggles, no save buttons.                           */
/*  Restricted to super_admin (gated by parent FeatureCoverageConsole).*/
/* ------------------------------------------------------------------ */

const ALL_ROLES = [
  'alumni',
  'student',
  'employer',
  'placement_officer',
  'admin',
  'super_admin',
];

export default function PermissionMatrixViewer() {
  const [search, setSearch] = useState('');
  const [visibleRoles, setVisibleRoles] = useState(
    Object.fromEntries(ALL_ROLES.map((r) => [r, true]))
  );

  // ─── Build the full list of unique permissions across all roles ────────
  const allPermissions = useMemo(() => {
    const permSet = new Set();
    Object.values(BASE_PERMISSIONS).forEach((perms) => {
      perms.forEach((p) => permSet.add(p));
    });
    return Array.from(permSet).sort();
  }, []);

  // ─── Build a lookup: permission → { role: boolean } ───────────────────
  const permissionMatrix = useMemo(() => {
    const matrix = {};
    allPermissions.forEach((perm) => {
      matrix[perm] = {};
      ALL_ROLES.forEach((role) => {
        const rolePerms = BASE_PERMISSIONS[role] || [];
        matrix[perm][role] = rolePerms.includes(perm);
      });
    });
    return matrix;
  }, [allPermissions]);

  // ─── Filter permissions by search text ────────────────────────────────
  const filteredPermissions = useMemo(() => {
    if (!search.trim()) return allPermissions;
    const q = search.toLowerCase();
    return allPermissions.filter((p) => p.toLowerCase().includes(q));
  }, [allPermissions, search]);

  // ─── Active (visible) roles ───────────────────────────────────────────
  const activeRoles = useMemo(
    () => ALL_ROLES.filter((r) => visibleRoles[r]),
    [visibleRoles]
  );

  // ─── Per-role permission counts (for summary row) ─────────────────────
  const roleCounts = useMemo(() => {
    const counts = {};
    ALL_ROLES.forEach((role) => {
      counts[role] = (BASE_PERMISSIONS[role] || []).length;
    });
    return counts;
  }, []);

  const toggleRole = (role) => {
    setVisibleRoles((prev) => ({ ...prev, [role]: !prev[role] }));
  };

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
