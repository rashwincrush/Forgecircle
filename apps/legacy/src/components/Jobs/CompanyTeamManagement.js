import React, { useState, useEffect, useCallback } from 'react';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import { toast } from 'react-hot-toast';
import {
  UserPlusIcon,
  UserMinusIcon,
  ShieldCheckIcon,
  ShieldExclamationIcon,
  XMarkIcon,
  ChevronDownIcon,
  ChevronUpIcon
} from '@heroicons/react/24/outline';

const ROLE_LABELS = {
  owner: 'Owner',
  admin: 'Admin',
  recruiter: 'Recruiter',
  member: 'Member',
  viewer: 'Viewer'
};

const ROLE_DESCRIPTIONS = {
  owner: 'Full control, can add/remove members, manage billing',
  admin: 'Can manage members, jobs, and all applications',
  recruiter: 'Can manage applicants, schedule interviews, and post jobs',
  member: 'Can view and edit jobs, view applicants',
  viewer: 'Read-only access to jobs and applicants'
};

const PERMISSION_LABELS = {
  view_jobs: 'View Jobs',
  edit_jobs: 'Edit Jobs',
  post_jobs: 'Post Jobs',
  view_applications: 'View Applications',
  manage_applications: 'Manage Applications',
  schedule_interviews: 'Schedule Interviews',
  send_offers: 'Send Offers',
  view_notes: 'View Internal Notes',
  manage_team: 'Manage Team Members'
};

// Default permission sets per role
const DEFAULT_PERMISSIONS = {
  owner: { view_jobs: true, edit_jobs: true, post_jobs: true, view_applications: true, manage_applications: true, schedule_interviews: true, send_offers: true, view_notes: true, manage_team: true },
  admin: { view_jobs: true, edit_jobs: true, post_jobs: true, view_applications: true, manage_applications: true, schedule_interviews: true, send_offers: true, view_notes: true, manage_team: true },
  recruiter: { view_jobs: true, edit_jobs: true, post_jobs: true, view_applications: true, manage_applications: true, schedule_interviews: true, send_offers: false, view_notes: true, manage_team: false },
  member: { view_jobs: true, edit_jobs: true, post_jobs: false, view_applications: true, manage_applications: false, schedule_interviews: false, send_offers: false, view_notes: false, manage_team: false },
  viewer: { view_jobs: true, edit_jobs: false, post_jobs: false, view_applications: true, manage_applications: false, schedule_interviews: false, send_offers: false, view_notes: false, manage_team: false },
};

const CompanyTeamManagement = ({ companyId }) => {
  const { user, userRole } = useAuth();
  const [teamMembers, setTeamMembers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  // Add member modal state
  const [addModalOpen, setAddModalOpen] = useState(false);
  const [newMemberEmail, setNewMemberEmail] = useState('');
  const [newMemberRole, setNewMemberRole] = useState('member');
  const [addingMember, setAddingMember] = useState(false);

  // Edit member modal state
  const [editModalOpen, setEditModalOpen] = useState(false);
  const [editingMember, setEditingMember] = useState(null);
  const [editRole, setEditRole] = useState('member');
  const [editPermissions, setEditPermissions] = useState({});
  const [updatingMember, setUpdatingMember] = useState(false);

  // Delete confirmation state
  const [deleteConfirmOpen, setDeleteConfirmOpen] = useState(false);
  const [deletingMember, setDeletingMember] = useState(null);
  const [removingMember, setRemovingMember] = useState(false);

  // Expanded member details
  const [expandedMemberId, setExpandedMemberId] = useState(null);

  const canManageTeam = userRole === 'employer' || userRole === 'admin' || userRole === 'super_admin';

  const fetchTeamMembers = useCallback(async () => {
    try {
      setLoading(true);
      const { data, error } = await supabase.rpc('get_company_team_members', {
        p_company_id: companyId
      });

      if (error) throw error;
      setTeamMembers(data || []);
    } catch (err) {
      setError(err.message);
      toast.error('Failed to load team members');
    } finally {
      setLoading(false);
    }
  }, [companyId]);

  useEffect(() => {
    fetchTeamMembers();
  }, [fetchTeamMembers]);

  const handleAddMember = async (e) => {
    e.preventDefault();
    if (!newMemberEmail.trim()) {
      toast.error('Please enter an email address');
      return;
    }

    setAddingMember(true);
    try {
      const { data, error } = await supabase.rpc('add_company_team_member', {
        p_company_id: companyId,
        p_user_email: newMemberEmail.trim(),
        p_role: newMemberRole
      });

      if (error) throw error;

      if (data?.success) {
        toast.success('Team member added successfully');
        setAddModalOpen(false);
        setNewMemberEmail('');
        setNewMemberRole('member');
        fetchTeamMembers();
      } else {
        toast.error(data?.error || 'Failed to add team member');
      }
    } catch (err) {
      toast.error(err.message || 'Failed to add team member');
    } finally {
      setAddingMember(false);
    }
  };

  const handleUpdateMember = async (e) => {
    e.preventDefault();
    if (!editingMember) return;

    setUpdatingMember(true);
    try {
      const { data, error } = await supabase.rpc('update_team_member_role', {
        p_member_id: editingMember.id,
        p_new_role: editRole,
        p_new_permissions: editPermissions
      });

      if (error) throw error;

      if (data?.success) {
        toast.success('Team member updated successfully');
        setEditModalOpen(false);
        setEditingMember(null);
        fetchTeamMembers();
      } else {
        toast.error(data?.error || 'Failed to update team member');
      }
    } catch (err) {
      toast.error(err.message || 'Failed to update team member');
    } finally {
      setUpdatingMember(false);
    }
  };

  const handleRemoveMember = async () => {
    if (!deletingMember) return;

    setRemovingMember(true);
    try {
      const { data, error } = await supabase.rpc('remove_team_member', {
        p_member_id: deletingMember.id
      });

      if (error) throw error;

      if (data?.success) {
        toast.success('Team member removed successfully');
        setDeleteConfirmOpen(false);
        setDeletingMember(null);
        fetchTeamMembers();
      } else {
        toast.error(data?.error || 'Failed to remove team member');
      }
    } catch (err) {
      toast.error(err.message || 'Failed to remove team member');
    } finally {
      setRemovingMember(false);
    }
  };

  const openEditModal = (member) => {
    setEditingMember(member);
    setEditRole(member.role);
    setEditPermissions(member.permissions || {});
    setEditModalOpen(true);
  };

  const togglePermission = (permission) => {
    setEditPermissions(prev => ({
      ...prev,
      [permission]: !prev[permission]
    }));
  };

  if (loading) {
    return (
      <div className="flex items-center justify-center py-12">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-600"></div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="bg-red-50 border border-red-200 rounded-lg p-4">
        <p className="text-red-800">{error}</p>
      </div>
    );
  }

  return (
    <div className="bg-white rounded-lg shadow">
      {/* Header */}
      <div className="px-6 py-4 border-b border-gray-200 flex justify-between items-center">
        <div>
          <h2 className="text-lg font-semibold text-gray-900">Team Members</h2>
          <p className="text-sm text-gray-500">{teamMembers.length} member{teamMembers.length !== 1 ? 's' : ''}</p>
        </div>
        {canManageTeam && (
          <button
            onClick={() => setAddModalOpen(true)}
            className="inline-flex items-center px-4 py-2 border border-transparent text-sm font-medium rounded-md text-white bg-indigo-600 hover:bg-indigo-700"
          >
            <UserPlusIcon className="h-4 w-4 mr-2" />
            Add Member
          </button>
        )}
      </div>

      {/* Team Members List */}
      <div className="divide-y divide-gray-200">
        {teamMembers.length === 0 ? (
          <div className="px-6 py-12 text-center">
            <ShieldExclamationIcon className="mx-auto h-12 w-12 text-gray-400" />
            <h3 className="mt-2 text-sm font-medium text-gray-900">No team members yet</h3>
            <p className="mt-1 text-sm text-gray-500">
              {canManageTeam ? 'Add team members to collaborate on job postings.' : 'Your team has no members yet.'}
            </p>
          </div>
        ) : (
          teamMembers.map((member) => (
            <div key={member.id} className="px-6 py-4">
              <div className="flex items-center justify-between">
                <div className="flex items-center space-x-4">
                  <div className="flex-shrink-0">
                    <div className="h-10 w-10 rounded-full bg-indigo-100 flex items-center justify-center">
                      <span className="text-indigo-600 font-medium">
                        {member.full_name?.charAt(0) || member.email?.charAt(0) || '?'}
                      </span>
                    </div>
                  </div>
                  <div>
                    <p className="text-sm font-medium text-gray-900">{member.full_name || 'Unknown'}</p>
                    <p className="text-sm text-gray-500">{member.email}</p>
                  </div>
                </div>
                <div className="flex items-center space-x-4">
                  <div className="text-right">
                    <span className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium ${
                      member.role === 'owner' ? 'bg-purple-100 text-purple-800' :
                      member.role === 'admin' ? 'bg-blue-100 text-blue-800' :
                      member.role === 'recruiter' ? 'bg-teal-100 text-teal-800' :
                      member.role === 'member' ? 'bg-green-100 text-green-800' :
                      'bg-gray-100 text-gray-800'
                    }`}>
                      {ROLE_LABELS[member.role] || member.role}
                    </span>
                    <p className="text-xs text-gray-500 mt-1">
                      {member.joined_at ? new Date(member.joined_at).toLocaleDateString() : 'Pending'}
                    </p>
                  </div>
                  {canManageTeam && member.user_id !== user?.id && (
                    <div className="flex items-center space-x-2">
                      <button
                        onClick={() => openEditModal(member)}
                        className="text-gray-400 hover:text-gray-600"
                        title="Edit member"
                      >
                        <ShieldCheckIcon className="h-5 w-5" />
                      </button>
                      <button
                        onClick={() => {
                          setDeletingMember(member);
                          setDeleteConfirmOpen(true);
                        }}
                        className="text-gray-400 hover:text-red-600"
                        title="Remove member"
                      >
                        <UserMinusIcon className="h-5 w-5" />
                      </button>
                    </div>
                  )}
                  <button
                    onClick={() => setExpandedMemberId(expandedMemberId === member.id ? null : member.id)}
                    className="text-gray-400 hover:text-gray-600"
                  >
                    {expandedMemberId === member.id ? (
                      <ChevronUpIcon className="h-5 w-5" />
                    ) : (
                      <ChevronDownIcon className="h-5 w-5" />
                    )}
                  </button>
                </div>
              </div>

              {/* Expanded Details */}
              {expandedMemberId === member.id && (
                <div className="mt-4 pt-4 border-t border-gray-200">
                  <div className="grid grid-cols-2 gap-4">
                    <div>
                      <p className="text-xs font-medium text-gray-500 uppercase">Role</p>
                      <p className="text-sm text-gray-900">{ROLE_LABELS[member.role]}</p>
                      <p className="text-xs text-gray-500">{ROLE_DESCRIPTIONS[member.role]}</p>
                    </div>
                    <div>
                      <p className="text-xs font-medium text-gray-500 uppercase">Joined</p>
                      <p className="text-sm text-gray-900">
                        {member.joined_at ? new Date(member.joined_at).toLocaleDateString() : 'Pending'}
                      </p>
                    </div>
                  </div>
                  {member.permissions && Object.keys(member.permissions).length > 0 && (
                    <div className="mt-4">
                      <p className="text-xs font-medium text-gray-500 uppercase mb-2">Permissions</p>
                      <div className="flex flex-wrap gap-2">
                        {Object.entries(member.permissions).map(([key, value]) => (
                          <span
                            key={key}
                            className={`inline-flex items-center px-2 py-1 rounded text-xs ${
                              value ? 'bg-green-100 text-green-800' : 'bg-gray-100 text-gray-600'
                            }`}
                          >
                            {value ? '✓' : '✗'} {PERMISSION_LABELS[key] || key}
                          </span>
                        ))}
                      </div>
                    </div>
                  )}
                </div>
              )}
            </div>
          ))
        )}
      </div>

      {/* Add Member Modal */}
      {addModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="bg-white rounded-lg shadow-xl max-w-md w-full p-6">
            <div className="flex justify-between items-center mb-4">
              <h3 className="text-lg font-semibold text-gray-900">Add Team Member</h3>
              <button
                onClick={() => setAddModalOpen(false)}
                className="text-gray-400 hover:text-gray-600"
              >
                <XMarkIcon className="h-6 w-6" />
              </button>
            </div>
            <form onSubmit={handleAddMember}>
              <div className="space-y-4">
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Email Address
                  </label>
                  <input
                    type="email"
                    value={newMemberEmail}
                    onChange={(e) => setNewMemberEmail(e.target.value)}
                    placeholder="colleague@company.com"
                    className="w-full px-3 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-indigo-500 focus:border-indigo-500"
                    required
                  />
                </div>
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Role
                  </label>
                  <select
                    value={newMemberRole}
                    onChange={(e) => setNewMemberRole(e.target.value)}
                    className="w-full px-3 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-indigo-500 focus:border-indigo-500"
                  >
                    <option value="viewer">Viewer - Read-only access</option>
                    <option value="member">Member - Can view and edit jobs</option>
                    <option value="recruiter">Recruiter - Can manage applicants and post jobs</option>
                    <option value="admin">Admin - Can manage members and jobs</option>
                  </select>
                  <p className="text-xs text-gray-500 mt-1">{ROLE_DESCRIPTIONS[newMemberRole]}</p>
                </div>
              </div>
              <div className="mt-6 flex justify-end space-x-3">
                <button
                  type="button"
                  onClick={() => setAddModalOpen(false)}
                  className="px-4 py-2 text-sm font-medium text-gray-700 hover:bg-gray-100 rounded-md"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={addingMember}
                  className="px-4 py-2 text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 rounded-md disabled:opacity-50"
                >
                  {addingMember ? 'Adding...' : 'Add Member'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Edit Member Modal */}
      {editModalOpen && editingMember && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="bg-white rounded-lg shadow-xl max-w-md w-full p-6">
            <div className="flex justify-between items-center mb-4">
              <h3 className="text-lg font-semibold text-gray-900">Edit Team Member</h3>
              <button
                onClick={() => setEditModalOpen(false)}
                className="text-gray-400 hover:text-gray-600"
              >
                <XMarkIcon className="h-6 w-6" />
              </button>
            </div>
            <form onSubmit={handleUpdateMember}>
              <div className="space-y-4">
                <div className="bg-gray-50 p-3 rounded-md">
                  <p className="text-sm font-medium text-gray-900">{editingMember.full_name || 'Unknown'}</p>
                  <p className="text-sm text-gray-500">{editingMember.email}</p>
                </div>
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Role
                  </label>
                  <select
                    value={editRole}
                    onChange={(e) => {
                      setEditRole(e.target.value);
                      // Apply default permissions for the selected role
                      const defaults = DEFAULT_PERMISSIONS[e.target.value];
                      if (defaults) setEditPermissions({ ...defaults });
                    }}
                    className="w-full px-3 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-indigo-500 focus:border-indigo-500"
                  >
                    <option value="viewer">Viewer - Read-only access</option>
                    <option value="member">Member - Can view and edit jobs</option>
                    <option value="recruiter">Recruiter - Can manage applicants and post jobs</option>
                    <option value="admin">Admin - Can manage members and jobs</option>
                    {editingMember.role === 'owner' && (
                      <option value="owner">Owner - Full control</option>
                    )}
                  </select>
                  <p className="text-xs text-gray-500 mt-1">{ROLE_DESCRIPTIONS[editRole]}</p>
                </div>
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-2">
                    Permissions
                  </label>
                  <div className="space-y-2">
                    {Object.entries(PERMISSION_LABELS).map(([key, label]) => (
                      <label key={key} className="flex items-center">
                        <input
                          type="checkbox"
                          checked={editPermissions[key] || false}
                          onChange={() => togglePermission(key)}
                          className="rounded border-gray-300 text-indigo-600 focus:ring-indigo-500"
                        />
                        <span className="ml-2 text-sm text-gray-700">{label}</span>
                      </label>
                    ))}
                  </div>
                </div>
              </div>
              <div className="mt-6 flex justify-end space-x-3">
                <button
                  type="button"
                  onClick={() => setEditModalOpen(false)}
                  className="px-4 py-2 text-sm font-medium text-gray-700 hover:bg-gray-100 rounded-md"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={updatingMember}
                  className="px-4 py-2 text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 rounded-md disabled:opacity-50"
                >
                  {updatingMember ? 'Updating...' : 'Update Member'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Delete Confirmation Modal */}
      {deleteConfirmOpen && deletingMember && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="bg-white rounded-lg shadow-xl max-w-md w-full p-6">
            <div className="flex items-center mb-4">
              <div className="flex-shrink-0">
                <ShieldExclamationIcon className="h-6 w-6 text-red-600" />
              </div>
              <div className="ml-3">
                <h3 className="text-lg font-semibold text-gray-900">Remove Team Member</h3>
                <p className="text-sm text-gray-500">
                  Are you sure you want to remove {deletingMember.full_name || deletingMember.email} from the team?
                </p>
              </div>
            </div>
            <div className="mt-6 flex justify-end space-x-3">
              <button
                onClick={() => setDeleteConfirmOpen(false)}
                className="px-4 py-2 text-sm font-medium text-gray-700 hover:bg-gray-100 rounded-md"
              >
                Cancel
              </button>
              <button
                onClick={handleRemoveMember}
                disabled={removingMember}
                className="px-4 py-2 text-sm font-medium text-white bg-red-600 hover:bg-red-700 rounded-md disabled:opacity-50"
              >
                {removingMember ? 'Removing...' : 'Remove Member'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

export default CompanyTeamManagement;
