import React, { useEffect, useState, useCallback } from 'react';
import { supabase } from '../utils/supabase';
import { Link } from 'react-router-dom';
import toast from 'react-hot-toast';
import { useFeatureFlag } from '../hooks/useFeatureFlag';
import { adminUpdateProfileApproval } from '../api/admin';
import { sendAccountApprovedEmail } from '../utils/emailService';
import { notifyGroupCreatorDecision } from '../api/groups';
import logger from '../utils/logger';
import {
  UsersIcon,
  BriefcaseIcon,
  CalendarIcon,
  AcademicCapIcon,
  UserGroupIcon,
  ExclamationTriangleIcon,
  CheckCircleIcon,
  ClockIcon,
  MagnifyingGlassIcon,
  ArrowPathIcon,
  ChevronDownIcon,
  DocumentCheckIcon,
} from '@heroicons/react/24/outline';

const CATEGORY_CONFIG = {
  profile_approval: {
    label: 'Profile Approvals',
    icon: UsersIcon,
    color: 'bg-blue-50 text-blue-700 border-blue-200',
    badgeColor: 'bg-blue-500',
    route: '/admin/users',
  },
  job_approval: {
    label: 'Job Approvals',
    icon: BriefcaseIcon,
    color: 'bg-emerald-50 text-emerald-700 border-emerald-200',
    badgeColor: 'bg-emerald-500',
    route: '/jobs',
  },
  event_approval: {
    label: 'Event Approvals',
    icon: CalendarIcon,
    color: 'bg-purple-50 text-purple-700 border-purple-200',
    badgeColor: 'bg-purple-500',
    route: '/events',
  },
  mentor_approval: {
    label: 'Mentor Approvals',
    icon: AcademicCapIcon,
    color: 'bg-slate-50 text-slate-700 border-slate-200',
    badgeColor: 'bg-slate-500',
    route: '/admin/mentor-approvals',
  },
  group_approval: {
    label: 'Group Approvals',
    icon: UserGroupIcon,
    color: 'bg-cyan-50 text-cyan-700 border-cyan-200',
    badgeColor: 'bg-cyan-500',
    route: '/admin/groups',
  },
  content_flagged: {
    label: 'Content Flagged',
    icon: ExclamationTriangleIcon,
    color: 'bg-red-50 text-red-700 border-red-200',
    badgeColor: 'bg-red-500',
    route: '/admin/reports',
  },
};

export default function AdminWorklistPage() {
  const [digestCounts, setDigestCounts] = useState({});
  const [loading, setLoading] = useState(true);
  const [selectedCategory, setSelectedCategory] = useState('all');
  const [searchQuery, setSearchQuery] = useState('');
  const [pendingItems, setPendingItems] = useState([]);
  const [selectedItems, setSelectedItems] = useState(new Set());
  const [batchActionLoading, setBatchActionLoading] = useState(false);
  const contentReportsEnabled = useFeatureFlag('content_reports_enabled');

  const fetchDigestCounts = useCallback(async () => {
    try {
      const { data, error } = await supabase
        .from('notification_digest_queue')
        .select('category, digest_sent')
        .eq('digest_sent', false);

      // If table doesn't exist or RLS blocks access, fall through to live counts
      const counts = {};
      if (!error && data) {
        (data || []).forEach((row) => {
          counts[row.category] = (counts[row.category] || 0) + 1;
        });
      }

      // Fallback: if digest queue is empty or unavailable, do live count queries so admin
      // never sees a false "0 pending" state when items are actually awaiting review
      const hasAnyDigest = Object.keys(counts).length > 0;
      if (!hasAnyDigest) {
        const [profileCount, jobCount, eventCount, mentorCount] = await Promise.all([
          supabase.from('profiles').select('id', { count: 'exact', head: true }).eq('approval_status', 'pending'),
          supabase.from('jobs').select('id', { count: 'exact', head: true }).eq('approval_status', 'pending'),
          supabase.from('events').select('id', { count: 'exact', head: true }).eq('approval_status', 'pending'),
          supabase.from('mentors').select('id', { count: 'exact', head: true }).eq('status', 'pending'),
        ]);
        if (profileCount.count > 0) counts.profile_approval = profileCount.count;
        if (jobCount.count > 0) counts.job_approval = jobCount.count;
        if (eventCount.count > 0) counts.event_approval = eventCount.count;
        if (mentorCount.count > 0) counts.mentor_approval = mentorCount.count;
      }

      setDigestCounts(counts);
    } catch (err) {
      logger.error('Failed to fetch digest counts:', err);
    }
  }, []);

  const fetchPendingApprovals = useCallback(async () => {
    setLoading(true);
    try {
      // Fetch pending profiles, jobs, events, mentors, and groups
      const [profileRes, jobRes, eventRes, mentorRes, groupRes] = await Promise.all([
        supabase
          .from('profiles_with_roles')
          .select('id, full_name, email, effective_role, approval_status, created_at')
          .eq('approval_status', 'pending')
          .order('created_at', { ascending: false })
          .limit(50),
        supabase
          .from('jobs')
          .select('id, title, approval_status, created_at, posted_by, company_name')
          .eq('approval_status', 'pending')
          .order('created_at', { ascending: false })
          .limit(50),
        supabase
          .from('events')
          .select('id, title, approval_status, created_at, created_by')
          .eq('approval_status', 'pending')
          .order('created_at', { ascending: false })
          .limit(50),
        supabase
          .from('mentors')
          .select('id, user_id, status, created_at, profiles!mentors_user_id_fkey(full_name, email)')
          .eq('status', 'pending')
          .order('created_at', { ascending: false })
          .limit(50),
        supabase
          .schema('public')
          .from('groups')
          .select('id, name, approval_status, is_approved, is_archived, is_rejected, created_at, created_by')
          .order('created_at', { ascending: false })
          .limit(50),
      ]);

      const items = [];

      (profileRes.data || []).forEach((p) =>
        items.push({
          id: p.id,
          type: 'profile_approval',
          title: p.full_name || p.email || 'Unnamed User',
          subtitle: `Role: ${p.effective_role} | Email: ${p.email}`,
          created_at: p.created_at,
          category: 'profile_approval',
        })
      );

      (jobRes.data || []).forEach((j) =>
        items.push({
          id: j.id,
          type: 'job_approval',
          title: j.title || 'Untitled Job',
          subtitle: `Company: ${j.company_name || 'Unknown'}`,
          created_at: j.created_at,
          category: 'job_approval',
        })
      );

      (eventRes.data || []).forEach((e) =>
        items.push({
          id: e.id,
          type: 'event_approval',
          title: e.title || 'Untitled Event',
          subtitle: 'Event awaiting approval',
          created_at: e.created_at,
          category: 'event_approval',
        })
      );

      (mentorRes.data || []).forEach((m) =>
        items.push({
          id: m.id,
          type: 'mentor_approval',
          title: m.profiles?.full_name || 'Mentor Application',
          subtitle: m.profiles?.email ? `Email: ${m.profiles.email}` : `User: ${m.user_id}`,
          created_at: m.created_at,
          category: 'mentor_approval',
        })
      );

      // Only include groups that are pending (not approved, not rejected, not archived)
      (groupRes.data || []).forEach((g) => {
        const isPending = !g.is_approved && !g.is_archived && !g.is_rejected &&
          (g.approval_status === 'pending' || (!g.approval_status && !g.is_approved));
        if (isPending) {
          items.push({
            id: g.id,
            type: 'group_approval',
            title: g.name || 'Untitled Group',
            subtitle: 'Group awaiting approval',
            created_at: g.created_at,
            category: 'group_approval',
            created_by: g.created_by,
          });
        }
      });

      items.sort((a, b) => new Date(b.created_at) - new Date(a.created_at));
      setPendingItems(items);
    } catch (err) {
      // Error fetching pending approvals — toast already shown
      toast.error('Failed to load approvals');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchDigestCounts();
    fetchPendingApprovals();
  }, [fetchDigestCounts, fetchPendingApprovals]);

  const handleRefresh = () => {
    fetchDigestCounts();
    fetchPendingApprovals();
    toast.success('Refreshed');
  };

  const handleSelectItem = (id) => {
    setSelectedItems((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  };

  const handleSelectAll = () => {
    const visibleIds = filteredItems.map((i) => i.id);
    const allSelected = visibleIds.every((id) => selectedItems.has(id));
    setSelectedItems((prev) => {
      const next = new Set(prev);
      if (allSelected) {
        visibleIds.forEach((id) => next.delete(id));
      } else {
        visibleIds.forEach((id) => next.add(id));
      }
      return next;
    });
  };

  const handleBatchApprove = async () => {
    if (selectedItems.size === 0) return;
    setBatchActionLoading(true);
    try {
      // Group by category for efficient batch updates
      const byCategory = {};
      pendingItems.forEach((item) => {
        if (selectedItems.has(item.id)) {
          byCategory[item.category] = byCategory[item.category] || [];
          byCategory[item.category].push(item.id);
        }
      });

      const promises = [];
      // P1 fix: Profile approvals must go through centralized RPC + send email notification.
      // Direct table updates bypass audit trail and don't notify the user.
      const selectedPendingItems = pendingItems.filter((item) => selectedItems.has(item.id));
      const profileItems = selectedPendingItems.filter((item) => item.category === 'profile_approval');
      for (const item of profileItems) {
        promises.push(
          adminUpdateProfileApproval({ profileId: item.id, decision: 'approve', notes: null })
            .then(async () => {
              // Extract email from subtitle: "Role: <role> | Email: <email>"
              const emailMatch = item.subtitle?.match(/Email:\s*(.+)/);
              const email = emailMatch ? emailMatch[1].trim() : null;
              if (email) {
                try {
                  await sendAccountApprovedEmail({
                    email,
                    first_name: item.title,
                    full_name: item.title,
                  });
                } catch (emailErr) {
                  // Non-critical: don't fail the batch if email fails
                  logger.warn('Failed to send approval email:', emailErr);
                }
              }
            })
        );
      }
      if (byCategory.job_approval?.length) {
        promises.push(
          supabase
            .from('jobs')
            .update({ approval_status: 'approved', updated_at: new Date().toISOString() })
            .in('id', byCategory.job_approval)
        );
      }
      if (byCategory.event_approval?.length) {
        promises.push(
          supabase
            .from('events')
            .update({ approval_status: 'approved', updated_at: new Date().toISOString() })
            .in('id', byCategory.event_approval)
        );
      }
      if (byCategory.mentor_approval?.length) {
        promises.push(
          supabase
            .from('mentors')
            .update({ status: 'approved', updated_at: new Date().toISOString() })
            .in('id', byCategory.mentor_approval)
        );
      }
      if (byCategory.group_approval?.length) {
        promises.push(
          supabase
            .schema('public')
            .from('groups')
            .update({ is_approved: true, approval_status: 'approved', updated_at: new Date().toISOString() })
            .in('id', byCategory.group_approval)
        );
        // P3 fix: Notify each group creator of approval (fire-and-forget)
        const groupItems = selectedPendingItems.filter((item) => item.category === 'group_approval');
        for (const item of groupItems) {
          if (item.created_by) {
            notifyGroupCreatorDecision({ creatorId: item.created_by, groupName: item.title, approved: true }).catch((e) => logger.warn('AdminWorklistPage: notifyGroupCreatorDecision failed:', e));
          }
        }
      }

      await Promise.all(promises);
      toast.success(`Approved ${selectedItems.size} items`);
      setSelectedItems(new Set());
      fetchPendingApprovals();
      fetchDigestCounts();
    } catch (err) {
      // Batch approve error — toast already shown
      toast.error('Batch approve failed');
    } finally {
      setBatchActionLoading(false);
    }
  };

  const filteredItems = pendingItems.filter((item) => {
    const matchesCategory = selectedCategory === 'all' || item.category === selectedCategory;
    const matchesSearch =
      !searchQuery ||
      item.title.toLowerCase().includes(searchQuery.toLowerCase()) ||
      item.subtitle.toLowerCase().includes(searchQuery.toLowerCase());
    return matchesCategory && matchesSearch;
  });

  const totalPending = Object.values(digestCounts).reduce((a, b) => a + b, 0);

  return (
    <div className="max-w-7xl mx-auto px-4 py-8">
      <div className="mb-8">
        <h1 className="text-3xl font-bold text-gray-900 flex items-center gap-3">
          <DocumentCheckIcon className="w-8 h-8 text-indigo-600" />
          Admin Worklist
        </h1>
        <p className="text-gray-500 mt-1">Review and approve pending items across all modules.</p>
      </div>

      {/* Summary Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-6 gap-4 mb-8">
        {Object.entries(CATEGORY_CONFIG)
          .filter(([key]) => contentReportsEnabled || key !== 'content_flagged')
          .map(([key, config]) => {
          const count = digestCounts[key] || 0;
          const Icon = config.icon;
          return (
            <button
              key={key}
              onClick={() => setSelectedCategory(selectedCategory === key ? 'all' : key)}
              className={`relative rounded-xl border p-4 text-left transition-all hover:shadow-md ${
                selectedCategory === key ? 'ring-2 ring-indigo-500 ' + config.color : 'bg-white border-gray-200'
              }`}
            >
              <div className="flex items-center justify-between mb-2">
                <Icon className={`w-5 h-5 ${selectedCategory === key ? '' : 'text-gray-400'}`} />
                {count > 0 && (
                  <span className={`inline-flex items-center px-2 py-0.5 rounded-full text-xs font-bold text-white ${config.badgeColor}`}>
                    {count}
                  </span>
                )}
              </div>
              <p className={`text-sm font-medium ${selectedCategory === key ? '' : 'text-gray-700'}`}>
                {config.label}
              </p>
              <p className={`text-xs mt-1 ${selectedCategory === key ? '' : 'text-gray-400'}`}>
                {count} pending
              </p>
            </button>
          );
        })}
      </div>

      {/* Critical Alert Banner */}
      {contentReportsEnabled && digestCounts.content_flagged > 0 && (
        <div className="mb-6 rounded-xl bg-red-50 border border-red-200 p-4 flex items-center gap-3">
          <ExclamationTriangleIcon className="w-6 h-6 text-red-600 flex-shrink-0" />
          <div>
            <p className="font-semibold text-red-800">Content flagged for review</p>
            <p className="text-sm text-red-600">{digestCounts.content_flagged} flagged items require immediate attention.</p>
          </div>
          <Link
            to="/admin/messaging"
            className="ml-auto text-sm font-medium text-red-700 hover:text-red-800 underline"
          >
            Review now
          </Link>
        </div>
      )}

      {/* Toolbar */}
      <div className="bg-white rounded-xl border border-gray-200 p-4 mb-6 flex flex-col sm:flex-row gap-4 items-center justify-between">
        <div className="flex items-center gap-3 w-full sm:w-auto">
          <div className="relative flex-1 sm:flex-none">
            <MagnifyingGlassIcon className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
            <input
              type="text"
              placeholder="Search approvals..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="pl-9 pr-4 py-2 border border-gray-200 rounded-lg text-sm w-full sm:w-64 focus:outline-none focus:ring-2 focus:ring-indigo-500"
              aria-label="Search approvals"
            />
          </div>
          <select
            value={selectedCategory}
            onChange={(e) => setSelectedCategory(e.target.value)}
            className="border border-gray-200 rounded-lg text-sm px-3 py-2 focus:outline-none focus:ring-2 focus:ring-indigo-500"
            aria-label="Filter by category"
          >
            <option value="all">All Categories</option>
            {Object.entries(CATEGORY_CONFIG)
              .filter(([key]) => contentReportsEnabled || key !== 'content_flagged')
              .map(([key, config]) => (
                <option key={key} value={key}>{config.label}</option>
              ))}
          </select>
        </div>

        <div className="flex items-center gap-3 w-full sm:w-auto">
          <button
            onClick={handleRefresh}
            className="flex items-center gap-2 px-3 py-2 text-sm text-gray-600 hover:text-gray-900 hover:bg-gray-50 rounded-lg transition-colors"
          >
            <ArrowPathIcon className="w-4 h-4" />
            Refresh
          </button>
          {selectedItems.size > 0 && (
            <>
              <span className="text-sm text-gray-500">{selectedItems.size} selected</span>
              <button
                onClick={handleBatchApprove}
                disabled={batchActionLoading}
                className="flex items-center gap-2 px-4 py-2 bg-emerald-600 text-white text-sm font-medium rounded-lg hover:bg-emerald-700 disabled:opacity-50 transition-colors"
              >
                <CheckCircleIcon className="w-4 h-4" />
                {batchActionLoading ? 'Approving...' : 'Approve Selected'}
              </button>
            </>
          )}
        </div>
      </div>

      {/* Items Table */}
      <div className="bg-white rounded-xl border border-gray-200 overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-sm text-left">
            <thead className="bg-gray-50 text-gray-600 font-medium">
              <tr>
                <th className="px-4 py-3 w-10">
                  <input
                    type="checkbox"
                    checked={filteredItems.length > 0 && filteredItems.every((i) => selectedItems.has(i.id))}
                    onChange={handleSelectAll}
                    className="rounded border-gray-300 text-indigo-600 focus:ring-indigo-500"
                    aria-label="Select all items"
                  />
                </th>
                <th className="px-4 py-3">Item</th>
                <th className="px-4 py-3">Category</th>
                <th className="px-4 py-3">Submitted</th>
                <th className="px-4 py-3 text-right">Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-100">
              {loading ? (
                <tr>
                  <td colSpan={5} className="px-4 py-12 text-center text-gray-400">
                    <ArrowPathIcon className="w-6 h-6 mx-auto animate-spin mb-2" />
                    Loading approvals...
                  </td>
                </tr>
              ) : filteredItems.length === 0 ? (
                <tr>
                  <td colSpan={5} className="px-4 py-12 text-center text-gray-400">
                    <CheckCircleIcon className="w-8 h-8 mx-auto mb-2 text-green-400" />
                    <p className="font-medium text-gray-500">All caught up!</p>
                    <p className="text-sm">No pending approvals in this category.</p>
                  </td>
                </tr>
              ) : (
                filteredItems.map((item) => {
                  const config = CATEGORY_CONFIG[item.category] || CATEGORY_CONFIG.profile_approval;
                  const Icon = config.icon;
                  return (
                    <tr key={`${item.category}-${item.id}`} className="hover:bg-gray-50 transition-colors">
                      <td className="px-4 py-3">
                        <input
                          type="checkbox"
                          checked={selectedItems.has(item.id)}
                          onChange={() => handleSelectItem(item.id)}
                          className="rounded border-gray-300 text-indigo-600 focus:ring-indigo-500"
                          aria-label={`Select ${item.title}`}
                        />
                      </td>
                      <td className="px-4 py-3">
                        <div className="flex items-center gap-3">
                          <div className={`p-2 rounded-lg ${config.color}`}>
                            <Icon className="w-4 h-4" />
                          </div>
                          <div>
                            <p className="font-medium text-gray-900">{item.title}</p>
                            <p className="text-xs text-gray-500">{item.subtitle}</p>
                          </div>
                        </div>
                      </td>
                      <td className="px-4 py-3">
                        <span className={`inline-flex items-center px-2 py-1 rounded-md text-xs font-medium ${config.color}`}>
                          {config.label}
                        </span>
                      </td>
                      <td className="px-4 py-3 text-gray-500">
                        <div className="flex items-center gap-1">
                          <ClockIcon className="w-3 h-3" />
                          {formatRelativeTime(item.created_at)}
                        </div>
                      </td>
                      <td className="px-4 py-3 text-right">
                        <Link
                          to={config.route}
                          className="inline-flex items-center gap-1 text-sm text-indigo-600 hover:text-indigo-800 font-medium"
                        >
                          Review
                          <ChevronDownIcon className="w-3 h-3 rotate-[-90deg]" />
                        </Link>
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Footer stats */}
      <div className="mt-6 grid grid-cols-1 md:grid-cols-3 gap-4">
        <div className="bg-indigo-50 rounded-xl p-4 border border-indigo-100">
          <p className="text-sm text-indigo-600 font-medium">Total Pending</p>
          <p className="text-2xl font-bold text-indigo-900">{totalPending}</p>
        </div>
        <div className="bg-emerald-50 rounded-xl p-4 border border-emerald-100">
          <p className="text-sm text-emerald-600 font-medium">Approved Today</p>
          <p className="text-2xl font-bold text-emerald-900">—</p>
        </div>
        <div className="bg-slate-50 rounded-xl p-4 border border-slate-100">
          <p className="text-sm text-slate-600 font-medium">Avg Response Time</p>
          <p className="text-2xl font-bold text-slate-900">&lt; 30 min</p>
        </div>
      </div>
    </div>
  );
}

function formatRelativeTime(dateString) {
  if (!dateString) return '';
  const date = new Date(dateString);
  const now = new Date();
  const seconds = Math.floor((now - date) / 1000);
  if (seconds < 60) return 'just now';
  const minutes = Math.floor(seconds / 60);
  if (minutes < 60) return `${minutes}m ago`;
  const hours = Math.floor(minutes / 60);
  if (hours < 24) return `${hours}h ago`;
  const days = Math.floor(hours / 24);
  return `${days}d ago`;
}
