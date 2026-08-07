import React, { useState, useEffect, useCallback } from 'react';
import { useAuth } from '../../../contexts/AuthContext';
import { toast } from 'react-hot-toast';
import { supabase } from '../../../utils/supabase';
import logger from '../../../utils/logger';
import {
  CheckIcon,
  XMarkIcon,
  EyeIcon,
  EyeSlashIcon,
  ArrowPathIcon,
  ClockIcon,
} from '@heroicons/react/24/outline';

const TABS = [
  { key: 'all', label: 'All' },
  { key: 'pending', label: 'Pending' },
  { key: 'rejected', label: 'Rejected' },
  { key: 'hidden', label: 'Hidden' },
];

const PAGE_SIZE = 50;

const DirectoryModerationQueue = () => {
  const { isAdmin } = useAuth();
  const [activeTab, setActiveTab] = useState('all');
  const [profiles, setProfiles] = useState([]);
  const [loading, setLoading] = useState(true);
  const [totalCount, setTotalCount] = useState(0);
  const [offset, setOffset] = useState(0);
  const [actionLoading, setActionLoading] = useState(false);
  const [reason, setReason] = useState('');
  const [selectedProfile, setSelectedProfile] = useState(null);
  const [selectedAction, setSelectedAction] = useState(null);

  const canAccess = isAdmin;

  const fetchQueue = useCallback(async () => {
    if (!canAccess) return;
    setLoading(true);
    try {
      const { data, error } = await supabase.rpc('admin_list_profiles_for_approval', {
        p_status: activeTab,
        p_limit: PAGE_SIZE,
        p_offset: offset,
      });
      if (error) throw error;
      setProfiles(data || []);
      if (data && data.length > 0) {
        setTotalCount(data[0].total_count);
      } else {
        setTotalCount(0);
      }
    } catch (err) {
      logger.error('Error fetching directory moderation queue:', err);
      toast.error('Failed to load moderation queue');
    } finally {
      setLoading(false);
    }
  }, [canAccess, activeTab, offset]);

  useEffect(() => {
    setOffset(0);
  }, [activeTab]);

  useEffect(() => {
    fetchQueue();
  }, [fetchQueue]);

  useEffect(() => {
    if (!canAccess) {
      toast.error('You do not have permission to access this page');
    }
  }, [canAccess]);

  const handleAction = async () => {
    if (!selectedProfile || !selectedAction) return;
    setActionLoading(true);
    try {
      const { data, error } = await supabase.rpc('admin_update_profile_approval', {
        p_profile_id: selectedProfile.id,
        p_action: selectedAction,
        p_reason: reason.trim() || null,
      });
      if (error) throw error;
      if (!data?.success) {
        throw new Error(data?.error || 'Action failed');
      }
      toast.success(`Profile ${selectedAction}d`);
      setReason('');
      setSelectedProfile(null);
      setSelectedAction(null);
      await fetchQueue();
    } catch (err) {
      logger.error('Directory moderation action failed:', err);
      toast.error(err?.message || 'Action failed. Please try again.');
    } finally {
      setActionLoading(false);
    }
  };

  const openAction = (profile, action) => {
    if (action === 'approve' || action === 'show') {
      setSelectedProfile(profile);
      setSelectedAction(action);
      setReason('');
    } else {
      setSelectedProfile(profile);
      setSelectedAction(action);
      setReason(profile.admin_notes || '');
    }
  };

  const closeAction = () => {
    setSelectedProfile(null);
    setSelectedAction(null);
    setReason('');
  };

  const statusBadge = (profile) => {
    const base = 'inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium';
    if (profile.approval_status === 'pending') {
      return <span className={`${base} bg-yellow-100 text-yellow-800`}>Pending</span>;
    }
    if (profile.approval_status === 'rejected') {
      return <span className={`${base} bg-red-100 text-red-800`}>Rejected</span>;
    }
    if (profile.is_hidden || !profile.show_in_directory) {
      return <span className={`${base} bg-gray-100 text-gray-800`}>Hidden</span>;
    }
    return <span className={`${base} bg-green-100 text-green-800`}>Approved</span>;
  };

  if (!canAccess) {
    return (
      <div className="p-6 text-center text-gray-600">
        You do not have permission to view this page.
      </div>
    );
  }

  return (
    <div className="p-6 max-w-7xl mx-auto">
      <div className="flex items-center justify-between mb-6">
        <div>
          <h1 className="text-2xl font-bold text-gray-900">Directory Moderation Queue</h1>
          <p className="text-sm text-gray-500 mt-1">
            Review, approve, reject, hide, or show alumni directory profiles.
          </p>
        </div>
        <button
          onClick={fetchQueue}
          disabled={loading}
          className="inline-flex items-center px-3 py-2 border border-gray-300 rounded-md text-sm font-medium text-gray-700 bg-white hover:bg-gray-50 disabled:opacity-50"
        >
          <ArrowPathIcon className={`w-4 h-4 mr-2 ${loading ? 'animate-spin' : ''}`} />
          Refresh
        </button>
      </div>

      <div className="flex gap-2 mb-6 border-b border-gray-200 pb-2">
        {TABS.map((tab) => (
          <button
            key={tab.key}
            onClick={() => setActiveTab(tab.key)}
            className={`px-4 py-2 text-sm font-medium rounded-t-lg transition-colors ${
              activeTab === tab.key
                ? 'text-ocean-600 border-b-2 border-ocean-600'
                : 'text-gray-500 hover:text-gray-700'
            }`}
          >
            {tab.label}
          </button>
        ))}
      </div>

      {loading && profiles.length === 0 ? (
        <div className="flex justify-center py-12">
          <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-600" />
        </div>
      ) : (
        <>
          <div className="overflow-x-auto bg-white rounded-lg shadow border border-gray-200">
            <table className="min-w-full divide-y divide-gray-200">
              <thead className="bg-gray-50">
                <tr>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Name</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Role</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Status</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Visibility</th>
                  <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Last Updated</th>
                  <th className="px-4 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">Actions</th>
                </tr>
              </thead>
              <tbody className="bg-white divide-y divide-gray-200">
                {profiles.map((profile) => (
                  <tr key={profile.id} className="hover:bg-gray-50">
                    <td className="px-4 py-3 whitespace-nowrap">
                      <div className="flex items-center">
                        <div className="text-sm font-medium text-gray-900">
                          {profile.full_name || 'Unnamed'}
                        </div>
                        {profile.is_mentor && (
                          <span className="ml-2 inline-flex items-center px-2 py-0.5 rounded text-xs font-medium bg-blue-100 text-blue-800">
                            Mentor
                          </span>
                        )}
                      </div>
                      <div className="text-xs text-gray-500">
                        {profile.headline || `${profile.current_job_title || ''} ${profile.company_name ? `at ${profile.company_name}` : ''}`}
                      </div>
                    </td>
                    <td className="px-4 py-3 whitespace-nowrap text-sm text-gray-700 capitalize">
                      {profile.role || '—'}
                    </td>
                    <td className="px-4 py-3 whitespace-nowrap">
                      {statusBadge(profile)}
                    </td>
                    <td className="px-4 py-3 whitespace-nowrap text-sm text-gray-700">
                      {profile.show_in_directory ? 'Visible' : 'Hidden'}
                      {profile.is_hidden && ' (force hidden)'}
                    </td>
                    <td className="px-4 py-3 whitespace-nowrap text-sm text-gray-500">
                      {profile.updated_at
                        ? new Date(profile.updated_at).toLocaleDateString()
                        : '—'}
                    </td>
                    <td className="px-4 py-3 whitespace-nowrap text-right text-sm font-medium">
                      <div className="flex items-center justify-end gap-2">
                        {profile.approval_status !== 'approved' && (
                          <button
                            onClick={() => openAction(profile, 'approve')}
                            title="Approve"
                            className="p-1.5 rounded-md text-green-700 hover:bg-green-50"
                          >
                            <CheckIcon className="w-5 h-5" />
                          </button>
                        )}
                        {profile.approval_status !== 'rejected' && (
                          <button
                            onClick={() => openAction(profile, 'reject')}
                            title="Reject"
                            className="p-1.5 rounded-md text-red-700 hover:bg-red-50"
                          >
                            <XMarkIcon className="w-5 h-5" />
                          </button>
                        )}
                        {!profile.is_hidden ? (
                          <button
                            onClick={() => openAction(profile, 'hide')}
                            title="Hide"
                            className="p-1.5 rounded-md text-gray-600 hover:bg-gray-100"
                          >
                            <EyeSlashIcon className="w-5 h-5" />
                          </button>
                        ) : (
                          <button
                            onClick={() => openAction(profile, 'show')}
                            title="Show"
                            className="p-1.5 rounded-md text-ocean-600 hover:bg-ocean-50"
                          >
                            <EyeIcon className="w-5 h-5" />
                          </button>
                        )}
                        <button
                          onClick={() => openAction(profile, 'review')}
                          title="Review notes"
                          className="p-1.5 rounded-md text-yellow-600 hover:bg-yellow-50"
                        >
                          <ClockIcon className="w-5 h-5" />
                        </button>
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
            {profiles.length === 0 && !loading && (
              <div className="p-8 text-center text-gray-500">No profiles to moderate.</div>
            )}
          </div>

          {totalCount > PAGE_SIZE && (
            <div className="flex items-center justify-between mt-4">
              <button
                onClick={() => setOffset((o) => Math.max(0, o - PAGE_SIZE))}
                disabled={offset === 0}
                className="px-3 py-2 border border-gray-300 rounded-md text-sm disabled:opacity-50"
              >
                Previous
              </button>
              <span className="text-sm text-gray-600">
                {offset + 1}–{Math.min(offset + profiles.length, totalCount)} of {totalCount}
              </span>
              <button
                onClick={() => setOffset((o) => o + PAGE_SIZE)}
                disabled={offset + profiles.length >= totalCount}
                className="px-3 py-2 border border-gray-300 rounded-md text-sm disabled:opacity-50"
              >
                Next
              </button>
            </div>
          )}
        </>
      )}

      {selectedProfile && selectedAction && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-50 p-4">
          <div className="bg-white rounded-lg shadow-lg max-w-md w-full p-6">
            <h3 className="text-lg font-medium text-gray-900 mb-2">
              {selectedAction === 'review' ? 'Add review notes' : `${selectedAction} profile`}
            </h3>
            <p className="text-sm text-gray-500 mb-4">
              {selectedProfile.full_name || 'Unnamed'}
            </p>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Reason / Notes
            </label>
            <textarea
              value={reason}
              onChange={(e) => setReason(e.target.value)}
              rows={3}
              className="w-full border border-gray-300 rounded-md p-2 text-sm focus:ring-ocean-500 focus:border-ocean-500"
              placeholder="Optional reason or notes..."
            />
            <div className="flex justify-end gap-2 mt-4">
              <button
                onClick={closeAction}
                className="px-4 py-2 border border-gray-300 rounded-md text-sm font-medium text-gray-700 hover:bg-gray-50"
              >
                Cancel
              </button>
              <button
                onClick={handleAction}
                disabled={actionLoading}
                className="px-4 py-2 rounded-md text-sm font-medium text-white bg-ocean-600 hover:bg-ocean-700 disabled:opacity-50"
              >
                {actionLoading ? 'Saving...' : 'Confirm'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

export default DirectoryModerationQueue;
