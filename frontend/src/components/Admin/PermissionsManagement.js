import React from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { ShieldCheckIcon, KeyIcon, CheckIcon, XIcon } from '@heroicons/react/24/outline';
import PropTypes from 'prop-types';

/**
 * PermissionsManagement - Displays role-permission matrix for enum-based roles.
 * The platform now uses profile.role enum (alumni, student, employer, admin, super_admin)
 * with feature-flag tier gating. This page provides a read-only reference of capabilities.
 */

const ROLE_PERMISSIONS = [
  {
    category: 'Platform Access',
    permissions: [
      { key: 'access:profile', label: 'View own profile', alumni: true, student: true, employer: true, admin: true, super_admin: true },
      { key: 'access:directory', label: 'Browse alumni directory', alumni: true, student: true, employer: true, admin: true, super_admin: true },
      { key: 'access:events', label: 'View events', alumni: true, student: true, employer: true, admin: true, super_admin: true },
      { key: 'access:jobs', label: 'View job board', alumni: true, student: true, employer: true, admin: true, super_admin: true },
      { key: 'access:messages', label: 'Send/receive messages', alumni: true, student: false, employer: false, admin: true, super_admin: true },
      { key: 'access:mentorship', label: 'Mentorship program', alumni: true, student: true, employer: false, admin: true, super_admin: true },
    ],
  },
  {
    category: 'Content Creation',
    permissions: [
      { key: 'create:events', label: 'Create/edit events', alumni: false, student: false, employer: false, admin: true, super_admin: true },
      { key: 'post:jobs', label: 'Post job listings', alumni: true, student: false, employer: true, admin: true, super_admin: true },
      { key: 'create:groups', label: 'Create groups/chapters', alumni: true, student: false, employer: false, admin: true, super_admin: true },
      { key: 'create:news', label: 'Publish news articles', alumni: false, student: false, employer: false, admin: true, super_admin: true },
    ],
  },
  {
    category: 'Administration',
    permissions: [
      { key: 'access:admin_console', label: 'Access admin console', alumni: false, student: false, employer: false, admin: true, super_admin: true },
      { key: 'manage:users', label: 'Approve/reject users', alumni: false, student: false, employer: false, admin: true, super_admin: true },
      { key: 'manage:roles', label: 'Change user roles', alumni: false, student: false, employer: false, admin: false, super_admin: true },
      { key: 'view:feedback_reports', label: 'View feedback reports', alumni: false, student: false, employer: false, admin: false, super_admin: true },
      { key: 'manage:system_settings', label: 'Edit system settings', alumni: false, student: false, employer: false, admin: false, super_admin: true },
      { key: 'delete:users', label: 'Hard-delete users', alumni: false, student: false, employer: false, admin: false, super_admin: true },
    ],
  },
  {
    category: 'Moderation',
    permissions: [
      { key: 'moderate:content', label: 'Moderate jobs/events/groups', alumni: false, student: false, employer: false, admin: true, super_admin: true },
      { key: 'moderate:messages', label: 'Moderate message reports', alumni: false, student: false, employer: false, admin: true, super_admin: true },
      { key: 'moderate:payments', label: 'Verify event payments', alumni: false, student: false, employer: false, admin: true, super_admin: true },
      { key: 'moderate:campaigns', label: 'Review campaigns', alumni: false, student: false, employer: false, admin: true, super_admin: true },
    ],
  },
];

const RoleHeader = ({ label, color }) => (
  <th className={`px-3 py-2 text-xs font-semibold text-center ${color}`}>{label}</th>
);

RoleHeader.propTypes = {
  label: PropTypes.string.isRequired,
  color: PropTypes.string,
};

const PermissionCell = ({ granted }) => (
  <td className="px-3 py-2 text-center">
    {granted ? (
      <CheckIcon className="h-5 w-5 text-green-600 mx-auto" aria-label="Granted" />
    ) : (
      <XIcon className="h-5 w-5 text-gray-300 mx-auto" aria-label="Not granted" />
    )}
  </td>
);

PermissionCell.propTypes = {
  granted: PropTypes.bool.isRequired,
};

const PermissionsManagement = () => {
  const { getUserRole } = useAuth();
  const isSuperAdmin = getUserRole() === 'super_admin';

  if (!isSuperAdmin) {
    return (
      <div className="bg-red-50 p-8 rounded-lg shadow-md text-center">
        <div className="text-red-600 mb-4">
          <ShieldCheckIcon className="h-12 w-12 mx-auto" />
        </div>
        <h3 className="text-lg font-medium text-red-800">Super Admin Access Required</h3>
        <p className="mt-2 text-sm text-red-700">
          You need Super Admin privileges to view the permissions matrix.
        </p>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <div className="bg-gradient-to-r from-blue-50 to-indigo-50 p-6 rounded-lg border border-blue-200">
        <div className="flex items-start">
          <div className="flex-shrink-0">
            <KeyIcon className="h-6 w-6 text-blue-600" />
          </div>
          <div className="ml-3">
            <h3 className="text-lg font-medium text-blue-900">Role & Permissions Matrix</h3>
            <p className="text-sm text-blue-700 mt-1">
              Reference guide for enum-based roles. Actual enforcement is via RPC guards + RLS + feature flags.
            </p>
          </div>
        </div>
      </div>

      {ROLE_PERMISSIONS.map((section) => (
        <div key={section.category} className="bg-white border border-gray-200 rounded-lg overflow-hidden">
          <div className="px-4 py-3 bg-gray-50 border-b border-gray-200">
            <h4 className="font-semibold text-gray-800">{section.category}</h4>
          </div>
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-gray-200">
              <thead className="bg-gray-50">
                <tr>
                  <th className="px-4 py-2 text-left text-xs font-semibold text-gray-500 uppercase">Permission</th>
                  <RoleHeader label="Alumni" color="text-indigo-600" />
                  <RoleHeader label="Student" color="text-green-600" />
                  <RoleHeader label="Employer" color="text-blue-600" />
                  <RoleHeader label="Admin" color="text-orange-600" />
                  <RoleHeader label="Super Admin" color="text-red-600" />
                </tr>
              </thead>
              <tbody className="bg-white divide-y divide-gray-200">
                {section.permissions.map((perm) => (
                  <tr key={perm.key} className="hover:bg-gray-50">
                    <td className="px-4 py-2 text-sm text-gray-900">{perm.label}</td>
                    <PermissionCell granted={perm.alumni} />
                    <PermissionCell granted={perm.student} />
                    <PermissionCell granted={perm.employer} />
                    <PermissionCell granted={perm.admin} />
                    <PermissionCell granted={perm.super_admin} />
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      ))}

      <div className="bg-yellow-50 border border-yellow-200 rounded-lg p-4">
        <div className="flex items-start">
          <ShieldCheckIcon className="h-5 w-5 text-yellow-600 mr-2 mt-0.5" />
          <div>
            <h4 className="text-yellow-900 font-medium text-sm">Admin Note</h4>
            <p className="text-sm text-yellow-800 mt-1">
              Granular permissions are now enforced via role checks and feature flag tier gates.
              To modify a user&apos;s capabilities, change their role or plan tier.
            </p>
          </div>
        </div>
      </div>
    </div>
  );
};

PermissionsManagement.propTypes = {};

export default PermissionsManagement;
