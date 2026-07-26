import React, { useState, useEffect, useCallback, useMemo } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import logger from '../../utils/logger';
import toast from 'react-hot-toast';
import { getFriendlyErrorMessage, toFriendlyToast } from '../../utils/errors';
import ContentDetailsModal from './ContentDetailsModal';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import { applyPendingFilters } from '../../utils/pendingFilters';
import {
  CheckCircleIcon, XCircleIcon, EyeIcon, ChatBubbleLeftRightIcon,
  BriefcaseIcon, DocumentTextIcon, UserCircleIcon, UserGroupIcon,
  CalendarIcon, ArrowPathIcon, ExclamationTriangleIcon, TrashIcon,
  ListBulletIcon, Squares2X2Icon
} from '@heroicons/react/24/outline';
import { deleteGroupRpc, notifyGroupCreatorDecision } from '../../api/groups';
import { ConfirmationDialog } from '../shared/ConfirmationDialog';

const ContentApproval = () => {
  const [selectedItem, setSelectedItem] = useState(null);
  const [isModalOpen, setIsModalOpen] = useState(false);
  const { profile } = useAuth();
  const [searchParams] = useSearchParams();

  const [pendingJobs, setPendingJobs] = useState([]);
  const [pendingEvents, setPendingEvents] = useState([]);
  const [pendingGroups, setPendingGroups] = useState([]);
  const [pendingOtherContent, setPendingOtherContent] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [filter, setFilter] = useState('all');
  const [statusFilter, setStatusFilter] = useState('pending');
  const [viewMode, setViewMode] = useState('list');
  const [groupsPage, setGroupsPage] = useState(1);
  const [hasMoreGroups, setHasMoreGroups] = useState(false);
  const [loadingMoreGroups, setLoadingMoreGroups] = useState(false);
  const GROUPS_PAGE_SIZE = 50;

  // Deep-link support: read ?type= and ?status= from URL on mount
  useEffect(() => {
    const typeParam = searchParams.get('type');
    const statusParam = searchParams.get('status');
    if (typeParam && ['all', 'job', 'event', 'group'].includes(typeParam)) {
      setFilter(typeParam);
    }
    if (statusParam && ['pending', 'approved', 'rejected'].includes(statusParam)) {
      setStatusFilter(statusParam);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []); // run once on mount only — intentionally omitting searchParams

  const [selectedIds, setSelectedIds] = useState(new Set());
  const [confirmDialog, setConfirmDialog] = useState(null);
  const [confirmLoading, setConfirmLoading] = useState(false);
  const [confirmReason, setConfirmReason] = useState('');
  const [deleteConfirmText, setDeleteConfirmText] = useState('');

  const isSuperAdmin = profile?.role === 'super_admin';

  const fetchPendingContent = useCallback(async () => {
    setLoading(true); setError(null);
    try {
      // Fetch jobs with individual error handling
      try {
        let jq = supabase.from('jobs').select('*, profiles:user_id(first_name, last_name, full_name), sharer:profiles!jobs_shared_by_profile_id_fkey(id, first_name, last_name, full_name)');
        if (statusFilter === 'pending') jq = applyPendingFilters(jq);
        else if (statusFilter === 'approved') jq = jq.eq('is_approved', true);
        else if (statusFilter === 'rejected') jq = jq.eq('is_rejected', true);
        const { data: jobs, error: je } = await jq.order('created_at', { ascending: false }).limit(50);
        if (je) throw je;
        setPendingJobs((jobs || []).map(i => ({ ...i, type: 'Job', content_type: 'job', creator: i.profiles, sharer: i.sharer })));
      } catch (err) {
        logger.error('Failed to fetch jobs:', err);
        setPendingJobs([]);
      }

      // Fetch events with individual error handling
      try {
        let eq = supabase.from('events').select('*, profiles:user_id(first_name, last_name, full_name)');
        if (statusFilter === 'pending') eq = eq.eq('approval_status', 'pending');
        else if (statusFilter === 'approved') eq = eq.eq('approval_status', 'approved');
        else if (statusFilter === 'rejected') eq = eq.eq('approval_status', 'rejected');
        const { data: events, error: ee } = await eq.order('created_at', { ascending: false }).limit(50);
        if (ee) throw ee;
        setPendingEvents((events || []).map(i => ({ ...i, type: 'Event', content_type: 'event', creator: i.profiles })));
      } catch (err) {
        logger.error('Failed to fetch events:', err);
        setPendingEvents([]);
      }

      // Fetch groups with individual error handling
      try {
        let gq = supabase.schema('forge').from('groups').select('*, profiles!groups_created_by_fkey(first_name, last_name, full_name)');
        if (statusFilter === 'pending') gq = applyPendingFilters(gq).eq('is_archived', false);
        else if (statusFilter === 'approved') gq = gq.eq('is_approved', true);
        else if (statusFilter === 'rejected') gq = gq.eq('is_rejected', true);
        const { data: groups, error: ge } = await gq
          .order('created_at', { ascending: false })
          .range(0, GROUPS_PAGE_SIZE - 1);
        if (ge) throw ge;
        setPendingGroups((groups || []).map(i => ({ ...i, type: 'Group', content_type: 'group', creator: i.profiles })));
        setHasMoreGroups((groups || []).length === GROUPS_PAGE_SIZE);
      } catch (err) {
        logger.error('Failed to fetch groups:', err);
        setPendingGroups([]);
      }

      // Fetch other content with individual error handling
      try {
        let oc = supabase.from('content_approvals').select('*, profiles:creator_id(first_name, last_name, full_name)');
        if (statusFilter === 'pending') oc = oc.eq('status', 'pending');
        else if (statusFilter === 'approved') oc = oc.eq('status', 'approved');
        else if (statusFilter === 'rejected') oc = oc.eq('status', 'rejected');
        const { data: other, error: oe } = await oc.order('created_at', { ascending: false }).limit(50);
        if (oe) throw oe;
        setPendingOtherContent((other || []).map(i => ({ ...i, type: 'Content', content_type: i.content_type || 'content', creator: i.profiles })));
      } catch (err) {
        logger.error('Failed to fetch other content:', err);
        setPendingOtherContent([]);
      }
    } catch (err) {
      setError(getFriendlyErrorMessage(err, 'Unable to load content'));
      logger.error('ContentApproval fetch error:', err);
    } finally { setLoading(false); }
  }, [statusFilter]);

  useEffect(() => { fetchPendingContent(); }, [fetchPendingContent]);

  // Reset groups pagination when status filter changes
  useEffect(() => { setGroupsPage(1); setHasMoreGroups(false); }, [statusFilter]);

  const loadMoreGroups = useCallback(async () => {
    const nextPage = groupsPage + 1;
    const offset = (nextPage - 1) * GROUPS_PAGE_SIZE;
    setLoadingMoreGroups(true);
    try {
      let gq = supabase.schema('forge').from('groups').select('*, profiles!groups_created_by_fkey(first_name, last_name, email)');
      if (statusFilter === 'pending') gq = applyPendingFilters(gq).eq('is_archived', false);
      else if (statusFilter === 'approved') gq = gq.eq('is_approved', true);
      else if (statusFilter === 'rejected') gq = gq.eq('is_rejected', true);
      const { data: groups, error: ge } = await gq
        .order('created_at', { ascending: false })
        .range(offset, offset + GROUPS_PAGE_SIZE - 1);
      if (ge) throw ge;
      const mapped = (groups || []).map(i => ({ ...i, type: 'Group', content_type: 'group', creator: i.profiles }));
      setPendingGroups(prev => [...prev, ...mapped]);
      setHasMoreGroups(mapped.length === GROUPS_PAGE_SIZE);
      setGroupsPage(nextPage);
    } catch (err) {
      logger.error('ContentApproval loadMoreGroups error:', err);
      toast.error('Failed to load more groups');
    } finally {
      setLoadingMoreGroups(false);
    }
  }, [groupsPage, statusFilter]);

  const allContent = useMemo(() => [...pendingJobs, ...pendingEvents, ...pendingGroups, ...pendingOtherContent], [pendingJobs, pendingEvents, pendingGroups, pendingOtherContent]);
  const filteredContent = useMemo(() => filter === 'all' ? allContent : allContent.filter(i => i.content_type === filter), [allContent, filter]);
  const selectableContent = useMemo(() => filteredContent.filter(i => ['job','event','group'].includes(i.content_type)), [filteredContent]);

  const toggleSelect = (item) => {
    setSelectedIds(prev => { const n = new Set(prev); const k = `${item.content_type}-${item.id}`; n.has(k) ? n.delete(k) : n.add(k); return n; });
  };
  const toggleSelectAll = () => {
    if (selectedIds.size === selectableContent.length && selectableContent.length > 0) { setSelectedIds(new Set()); }
    else { setSelectedIds(new Set(selectableContent.map(i => `${i.content_type}-${i.id}`))); }
  };
  const isSelected = (item) => selectedIds.has(`${item.content_type}-${item.id}`);
  const allSelected = selectableContent.length > 0 && selectedIds.size === selectableContent.length;
  const getSelectedItems = () => selectableContent.filter(isSelected);

  const getModerationStatus = (item) => {
    if (item.content_type === 'job') return item.is_approved ? 'approved' : item.is_rejected ? 'rejected' : 'pending';
    if (item.content_type === 'group') return item.is_approved ? 'approved' : item.is_rejected ? 'rejected' : 'pending';
    if (item.content_type === 'event') return item.approval_status || 'pending';
    return item.status || 'pending';
  };

  const removeFromState = (id, content_type) => {
    if (content_type === 'job') setPendingJobs(p => p.filter(x => x.id !== id));
    else if (content_type === 'event') setPendingEvents(p => p.filter(x => x.id !== id));
    else if (content_type === 'group') setPendingGroups(p => p.filter(x => x.id !== id));
    else setPendingOtherContent(p => p.filter(x => x.id !== id));
    setSelectedIds(prev => { const n = new Set(prev); n.delete(`${content_type}-${id}`); return n; });
  };

  const handleApprove = async (item) => {
    const { id, content_type } = item;
    try {
      if (content_type === 'job') {
        const { error: e } = await supabase.rpc('admin_set_job_approval', { p_job_id: id, p_approved: true, p_rejected: false, p_reason: null });
        if (e) throw e;
      } else if (content_type === 'group') {
        const { error: e } = await supabase.schema('forge').rpc('admin_review_group', { p_group_id: id, p_action: 'approve' });
        if (e) throw e;
        // P3 fix: Notify group creator of approval (fire-and-forget)
        if (item.created_by) {
          notifyGroupCreatorDecision({ creatorId: item.created_by, groupName: item.name || 'Group', approved: true }).catch(() => {});
        }
      } else if (content_type === 'event') {
        const { error: e } = await supabase.rpc('admin_approve_event', { p_event_id: id });
        if (e) throw e;
      } else {
        await supabase.from('content_approvals').update({ status: 'approved', reviewer_id: profile?.id, reviewed_at: new Date().toISOString() }).eq('id', id);
      }
      toast.success(`${item.type} approved`);
      removeFromState(id, content_type);
      fetchPendingContent();
    } catch (err) { toFriendlyToast(toast, err, `Failed to approve ${content_type}`); }
  };

  const handleReject = async (item, reason) => {
    const { id, content_type } = item;
    try {
      if (content_type === 'job') {
        const { error: e } = await supabase.rpc('admin_set_job_approval', { p_job_id: id, p_approved: false, p_rejected: true, p_reason: reason || null });
        if (e) throw e;
      } else if (content_type === 'group') {
        const { error: e } = await supabase.schema('forge').rpc('admin_review_group', { p_group_id: id, p_action: 'reject', p_reason: reason || null });
        if (e) throw e;
        // P3 fix: Notify group creator of rejection (fire-and-forget)
        if (item.created_by) {
          notifyGroupCreatorDecision({ creatorId: item.created_by, groupName: item.name || 'Group', approved: false, reason }).catch(() => {});
        }
      } else if (content_type === 'event') {
        const { error: e } = await supabase.rpc('admin_reject_event', { p_event_id: id, p_reason: reason || null });
        if (e) throw e;
      } else {
        const { error: e } = await supabase.from('content_approvals').update({ status: 'rejected', reviewer_id: profile?.id, reviewed_at: new Date().toISOString(), rejection_reason: reason || null }).eq('id', id);
        if (e) throw e;
      }
      toast.success(`${item.type} rejected`);
      removeFromState(id, content_type);
      fetchPendingContent();
    } catch (err) { toFriendlyToast(toast, err, `Failed to reject ${content_type}`); }
  };

  const handleDelete = async (item) => {
    const { id, content_type } = item;
    try {
      if (content_type === 'job') { const { error: e } = await supabase.rpc('admin_delete_job', { p_job_id: id }); if (e) throw e; }
      else if (content_type === 'event') { const { error: e } = await supabase.rpc('admin_delete_event', { p_event_id: id }); if (e) throw e; }
      else if (content_type === 'group') { await deleteGroupRpc(id); }
      else { await supabase.from('content_approvals').delete().eq('id', id); }
      toast.success(`${item.type} deleted`);
      removeFromState(id, content_type);
      fetchPendingContent();
    } catch (err) { toFriendlyToast(toast, err, `Failed to delete ${content_type}`); }
  };

  const openConfirm = (type, item = null, items = null) => { setConfirmDialog({ type, item, items }); setConfirmReason(''); setDeleteConfirmText(''); };
  const closeConfirm = () => { setConfirmDialog(null); setConfirmLoading(false); setConfirmReason(''); setDeleteConfirmText(''); };

  const runConfirm = async () => {
    if (!confirmDialog) return;
    setConfirmLoading(true);
    try {
      if (confirmDialog.type === 'approve-single') { await handleApprove(confirmDialog.item); }
      else if (confirmDialog.type === 'approve-bulk') { for (const it of confirmDialog.items || []) await handleApprove(it); toast.success(`Approved ${confirmDialog.items.length} items`); }
      else if (confirmDialog.type === 'reject-single') { const r = String(confirmReason || '').trim(); if (!r) { toast.error('Please provide a rejection reason'); setConfirmLoading(false); return; } await handleReject(confirmDialog.item, r); }
      else if (confirmDialog.type === 'reject-bulk') { const r = String(confirmReason || '').trim(); if (!r) { toast.error('Please provide a rejection reason'); setConfirmLoading(false); return; } for (const it of confirmDialog.items || []) await handleReject(it, r); toast.success(`Rejected ${confirmDialog.items.length} items`); }
      else if (confirmDialog.type === 'delete-single') { await handleDelete(confirmDialog.item); }
      else if (confirmDialog.type === 'delete-bulk') { if (deleteConfirmText.trim().toUpperCase() !== 'DELETE') { toast.error('Type DELETE to confirm'); setConfirmLoading(false); return; } for (const it of confirmDialog.items || []) await handleDelete(it); toast.success(`Deleted ${confirmDialog.items.length} items`); }
      closeConfirm();
    } catch (err) { logger.error('Confirm action error:', err); toFriendlyToast(toast, err, 'Action failed'); } finally { setConfirmLoading(false); }
  };

  const handleViewDetails = (item) => { setSelectedItem(item); setIsModalOpen(true); };

  const getContentTypeIcon = (type) => {
    switch(type) { case 'post': return <DocumentTextIcon className="w-5 h-5 text-ocean-600" />; case 'comment': return <ChatBubbleLeftRightIcon className="w-5 h-5 text-green-500" />; case 'job': return <BriefcaseIcon className="w-5 h-5 text-indigo-600" />; case 'event': return <CalendarIcon className="w-5 h-5 text-amber-600" />; case 'group': return <UserGroupIcon className="w-5 h-5 text-purple-600" />; case 'user': return <UserCircleIcon className="w-5 h-5 text-blue-500" />; default: return <DocumentTextIcon className="w-5 h-5 text-gray-500" />; }
  };
  const formatDate = (s) => s ? new Date(s).toLocaleDateString('en-US', { month: 'short', day: 'numeric' }) : '';

  const renderListItem = (item) => {
    const status = getModerationStatus(item);
    const selected = isSelected(item);
    const canSelect = ['job','event','group'].includes(item.content_type);
    return (
      <li key={`${item.content_type}-${item.id}`} className={`px-4 py-4 sm:px-6 flex items-center gap-4 hover:bg-gray-50 transition-colors ${selected ? 'bg-ocean-50/50' : ''}`}>
        {canSelect && (
          <div className="flex-shrink-0"><input type="checkbox" checked={selected} onChange={() => toggleSelect(item)} className="w-4 h-4 text-ocean-600 border-gray-300 rounded focus:ring-ocean-500 cursor-pointer" /></div>
        )}
        <div className="flex-shrink-0"><div className="w-10 h-10 rounded-full bg-gray-100 flex items-center justify-center">{getContentTypeIcon(item.content_type)}</div></div>
        <div className="flex-1 min-w-0">
          <div className="flex items-center justify-between">
            <p className="text-sm font-medium text-gray-900 truncate">{item.title || item.job_title || item.name || 'Untitled'} <span className="ml-2 inline-flex items-center px-2 py-0.5 rounded text-xs font-medium bg-gray-100 text-gray-700 capitalize">{item.content_type}</span></p>
            <span className={`inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium ${status==='approved'?'bg-green-100 text-green-800':status==='rejected'?'bg-red-100 text-red-800':'bg-yellow-100 text-yellow-800'}`}>{status}</span>
          </div>
          <p className="mt-1 text-xs text-gray-500">by {item.creator?.first_name || item.creator?.email || 'Unknown'} &middot; {formatDate(item.created_at)}</p>
          {item.content_type === 'job' && (item.job_origin === 'alumni_shared' || item.shared_by_profile_id) && (
            <p className="mt-1 text-xs text-gray-600">
              Shared by {[item.sharer?.first_name, item.sharer?.last_name].filter(Boolean).join(' ') || item.sharer?.full_name || 'alumni'}
            </p>
          )}
          {item.rejection_reason && <p className="mt-1 text-xs text-red-600">Reason: {item.rejection_reason}</p>}
        </div>
        <div className="flex items-center gap-1 flex-shrink-0">
          <button title="View" onClick={() => handleViewDetails(item)} className="inline-flex items-center justify-center w-9 h-9 rounded-lg text-gray-500 hover:text-gray-700 hover:bg-gray-100"><EyeIcon className="w-5 h-5" /></button>
          <button title="Approve" onClick={() => openConfirm('approve-single', item)} disabled={status==='approved'} className={`inline-flex items-center justify-center w-9 h-9 rounded-lg ${status==='approved'?'text-green-300 cursor-not-allowed':'text-green-600 hover:text-green-800 hover:bg-green-100'}`}><CheckCircleIcon className="w-5 h-5" /></button>
          <button title="Reject" onClick={() => openConfirm('reject-single', item)} disabled={status==='rejected'} className={`inline-flex items-center justify-center w-9 h-9 rounded-lg ${status==='rejected'?'text-red-300 cursor-not-allowed':'text-red-600 hover:text-red-800 hover:bg-red-100'}`}><XCircleIcon className="w-5 h-5" /></button>
          {isSuperAdmin && ['job','event','group'].includes(item.content_type) && (
            <button title="Delete" onClick={() => openConfirm('delete-single', item)} className="inline-flex items-center justify-center w-9 h-9 rounded-lg text-red-700 hover:text-red-900 hover:bg-red-100"><TrashIcon className="w-5 h-5" /></button>
          )}
        </div>
      </li>
    );
  };

  const renderGridItem = (item) => {
    const status = getModerationStatus(item);
    const selected = isSelected(item);
    const canSelect = ['job','event','group'].includes(item.content_type);
    return (
      <div key={`${item.content_type}-${item.id}`} className={`relative bg-white rounded-lg border border-gray-200 shadow-sm p-4 hover:shadow-md transition-shadow ${selected ? 'ring-2 ring-ocean-500 border-ocean-300' : ''}`}>
        {canSelect && <div className="absolute top-3 left-3"><input type="checkbox" checked={selected} onChange={() => toggleSelect(item)} className="w-4 h-4 text-ocean-600 border-gray-300 rounded focus:ring-ocean-500 cursor-pointer" /></div>}
        <div className="flex items-center gap-3 mb-3">
          <div className="w-10 h-10 rounded-full bg-gray-100 flex items-center justify-center">{getContentTypeIcon(item.content_type)}</div>
          <div className="flex-1 min-w-0">
            <p className="text-sm font-medium text-gray-900 truncate">{item.title || item.job_title || item.name || 'Untitled'}</p>
            <p className="text-xs text-gray-500">{item.content_type} &middot; {formatDate(item.created_at)}</p>
            {item.content_type === 'job' && (item.job_origin === 'alumni_shared' || item.shared_by_profile_id) && (
              <p className="text-xs text-gray-600 truncate">
                Shared by {[item.sharer?.first_name, item.sharer?.last_name].filter(Boolean).join(' ') || item.sharer?.full_name || 'alumni'}
              </p>
            )}
          </div>
        </div>
        <div className="flex items-center justify-between">
          <span className={`inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium ${status==='approved'?'bg-green-100 text-green-800':status==='rejected'?'bg-red-100 text-red-800':'bg-yellow-100 text-yellow-800'}`}>{status}</span>
          <div className="flex items-center gap-1">
            <button title="View" onClick={() => handleViewDetails(item)} className="p-1.5 rounded-lg text-gray-500 hover:bg-gray-100"><EyeIcon className="w-4 h-4" /></button>
            <button title="Approve" onClick={() => openConfirm('approve-single', item)} disabled={status==='approved'} className={`p-1.5 rounded-lg ${status==='approved'?'text-green-300':'text-green-600 hover:bg-green-100'}`}><CheckCircleIcon className="w-4 h-4" /></button>
            <button title="Reject" onClick={() => openConfirm('reject-single', item)} disabled={status==='rejected'} className={`p-1.5 rounded-lg ${status==='rejected'?'text-red-300':'text-red-600 hover:bg-red-100'}`}><XCircleIcon className="w-4 h-4" /></button>
            {isSuperAdmin && ['job','event','group'].includes(item.content_type) && (
              <button title="Delete" onClick={() => openConfirm('delete-single', item)} className="p-1.5 rounded-lg text-red-700 hover:bg-red-100"><TrashIcon className="w-4 h-4" /></button>
            )}
          </div>
        </div>
      </div>
    );
  };

  const selectedItems = getSelectedItems();
  const hasSelection = selectedItems.length > 0;

  const renderConfirmBody = () => {
    if (!confirmDialog) return null;
    if (confirmDialog.type === 'reject-single') {
      return <div className="mt-4"><label className="block text-sm font-medium text-gray-700 mb-2">Rejection reason</label><textarea className="w-full rounded-lg border border-gray-300 p-3 text-sm focus:ring-2 focus:ring-red-500 focus:border-red-500 outline-none" rows={3} value={confirmReason} onChange={e => setConfirmReason(e.target.value)} placeholder="Why are you rejecting this?" autoFocus /></div>;
    }
    if (confirmDialog.type === 'reject-bulk') {
      return <div className="mt-4"><p className="text-sm text-gray-600 mb-2">You are about to reject {confirmDialog.items?.length} items:</p><ul className="max-h-32 overflow-y-auto text-sm text-gray-700 space-y-1 bg-gray-50 rounded-lg p-3">{confirmDialog.items?.map(item => <li key={`${item.content_type}-${item.id}`} className="truncate">{item.title || item.job_title || item.name || 'Untitled'} ({item.content_type})</li>)}</ul><label className="block text-sm font-medium text-gray-700 mt-4 mb-2">Rejection reason (applied to all)</label><textarea className="w-full rounded-lg border border-gray-300 p-3 text-sm focus:ring-2 focus:ring-red-500 focus:border-red-500 outline-none" rows={3} value={confirmReason} onChange={e => setConfirmReason(e.target.value)} placeholder="Reason for rejecting all selected items" autoFocus /></div>;
    }
    if (confirmDialog.type === 'delete-bulk') {
      return <div className="mt-4"><p className="text-sm text-gray-600 mb-2">You are about to permanently delete {confirmDialog.items?.length} items:</p><ul className="max-h-32 overflow-y-auto text-sm text-gray-700 space-y-1 bg-red-50 rounded-lg p-3 border border-red-100">{confirmDialog.items?.map(item => <li key={`${item.content_type}-${item.id}`} className="truncate">{item.title || item.job_title || item.name || 'Untitled'} ({item.content_type})</li>)}</ul><p className="text-sm text-red-600 mt-4 font-medium">This cannot be undone.</p><label className="block text-sm font-medium text-gray-700 mt-3 mb-2">Type <span className="font-bold text-red-600">DELETE</span> to confirm:</label><input type="text" className="w-full rounded-lg border border-gray-300 p-3 text-sm focus:ring-2 focus:ring-red-500 focus:border-red-500 outline-none" value={deleteConfirmText} onChange={e => setDeleteConfirmText(e.target.value)} placeholder="DELETE" autoFocus /></div>;
    }
    if (confirmDialog.type === 'approve-bulk') {
      return <div className="mt-4"><p className="text-sm text-gray-600 mb-2">You are about to approve {confirmDialog.items?.length} items:</p><ul className="max-h-32 overflow-y-auto text-sm text-gray-700 space-y-1 bg-gray-50 rounded-lg p-3">{confirmDialog.items?.map(item => <li key={`${item.content_type}-${item.id}`} className="truncate">{item.title || item.job_title || item.name || 'Untitled'} ({item.content_type})</li>)}</ul></div>;
    }
    if (confirmDialog.type === 'delete-single') {
      return <div className="mt-4"><p className="text-sm text-red-600 font-medium">This action cannot be undone. All related data will be permanently removed.</p></div>;
    }
    return null;
  };

  const getConfirmProps = () => {
    if (!confirmDialog) return null;
    const base = { isOpen: true, onClose: closeConfirm, onConfirm: runConfirm, loading: confirmLoading };
    switch (confirmDialog.type) {
      case 'approve-single': return { ...base, title: 'Approve Content', description: `Approve this ${confirmDialog.item?.content_type || 'item'}?`, confirmText: 'Approve', variant: 'info' };
      case 'approve-bulk': return { ...base, title: `Approve ${confirmDialog.items?.length} Items`, description: 'Approve all selected items?', confirmText: 'Approve', variant: 'info' };
      case 'reject-single': return { ...base, title: 'Reject Content', description: `Reject this ${confirmDialog.item?.content_type || 'item'}?`, confirmText: 'Reject', variant: 'danger' };
      case 'reject-bulk': return { ...base, title: `Reject ${confirmDialog.items?.length} Items`, description: 'Reject all selected items with the same reason?', confirmText: 'Reject', variant: 'danger' };
      case 'delete-single': return { ...base, title: 'Delete Permanently', description: `Are you sure you want to permanently delete this ${confirmDialog.item?.content_type || 'item'}?`, confirmText: 'Delete', variant: 'danger', itemName: confirmDialog.item?.title || confirmDialog.item?.job_title || confirmDialog.item?.name || 'Item' };
      case 'delete-bulk': return { ...base, title: `Delete ${confirmDialog.items?.length} Items`, description: 'Permanently delete all selected items?', confirmText: 'Delete Permanently', variant: 'danger' };
      default: return null;
    }
  };
  const confirmProps = getConfirmProps();

  return (
    <div className="space-y-4">
      <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-4">
        <div>
          <h2 className="text-xl font-bold text-gray-900">Content Moderation</h2>
          <p className="text-sm text-gray-500">Review and manage user-submitted content in one place.</p>
          {isSuperAdmin && (
            <div className="mt-2 flex flex-wrap gap-2">
              <Link to="/admin/groups" className="inline-flex items-center px-3 py-1 text-xs font-medium rounded-md bg-purple-50 text-purple-700 hover:bg-purple-100 border border-purple-200"><UserGroupIcon className="h-3.5 w-3.5 mr-1" />Groups Admin</Link>
              <Link to="/jobs/manage" className="inline-flex items-center px-3 py-1 text-xs font-medium rounded-md bg-indigo-50 text-indigo-700 hover:bg-indigo-100 border border-indigo-200"><BriefcaseIcon className="h-3.5 w-3.5 mr-1" />Jobs Admin</Link>
            </div>
          )}
        </div>
        <div className="flex flex-col sm:flex-row sm:flex-wrap sm:items-center gap-2 w-full md:w-auto">
          <select value={filter} onChange={e => setFilter(e.target.value)} className="w-full sm:w-auto block rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm">
            <option value="all">All Content</option>
            <option value="job">Jobs</option>
            <option value="event">Events</option>
            <option value="group">Groups</option>
          </select>
          <select value={statusFilter} onChange={e => setStatusFilter(e.target.value)} className="w-full sm:w-auto block rounded-md border-gray-300 shadow-sm focus:border-ocean-500 focus:ring-ocean-500 sm:text-sm">
            <option value="pending">Pending</option>
            <option value="approved">Approved</option>
            <option value="rejected">Rejected</option>
            <option value="all">All</option>
          </select>
          <div className="flex w-full sm:w-auto rounded-md shadow-sm" role="group">
            <button type="button" onClick={() => setViewMode('list')} className={`relative inline-flex items-center px-3 py-2 rounded-l-md border ${viewMode==='list'?'bg-ocean-600 text-white border-ocean-600':'bg-white text-gray-700 border-gray-300 hover:bg-gray-50'}`}><ListBulletIcon className="w-4 h-4 mr-1" />List</button>
            <button type="button" onClick={() => setViewMode('grid')} className={`relative inline-flex items-center px-3 py-2 rounded-r-md border ${viewMode==='grid'?'bg-ocean-600 text-white border-ocean-600':'bg-white text-gray-700 border-gray-300 hover:bg-gray-50'}`}><Squares2X2Icon className="w-4 h-4 mr-1" />Grid</button>
          </div>
          <button onClick={fetchPendingContent} className="inline-flex items-center justify-center min-h-[44px] px-3 py-2 border border-gray-300 shadow-sm text-sm leading-4 font-medium rounded-md text-gray-700 bg-white hover:bg-gray-50 w-full sm:w-auto"><ArrowPathIcon className="w-4 h-4 mr-1" />Refresh</button>
        </div>
      </div>

      {hasSelection && (
        <div className="bg-ocean-50 border border-ocean-200 rounded-lg px-4 py-3 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
          <p className="text-sm font-medium text-ocean-800">{selectedItems.length} item{selectedItems.length !== 1 ? 's' : ''} selected</p>
          <div className="flex items-center gap-2 flex-wrap">
            <button onClick={() => openConfirm('approve-bulk', null, selectedItems)} className="inline-flex items-center px-3 py-1.5 bg-green-50 text-green-700 rounded-lg text-sm font-medium hover:bg-green-100 border border-green-200"><CheckCircleIcon className="w-4 h-4 mr-1" />Approve</button>
            <button onClick={() => openConfirm('reject-bulk', null, selectedItems)} className="inline-flex items-center px-3 py-1.5 bg-red-50 text-red-700 rounded-lg text-sm font-medium hover:bg-red-100 border border-red-200"><XCircleIcon className="w-4 h-4 mr-1" />Reject</button>
            {isSuperAdmin && (
              <button onClick={() => openConfirm('delete-bulk', null, selectedItems)} className="inline-flex items-center px-3 py-1.5 bg-red-100 text-red-800 rounded-lg text-sm font-medium hover:bg-red-200 border border-red-300"><TrashIcon className="w-4 h-4 mr-1" />Delete</button>
            )}
            <button onClick={() => setSelectedIds(new Set())} className="inline-flex items-center px-3 py-1.5 bg-white text-gray-600 rounded-lg text-sm font-medium hover:bg-gray-50 border border-gray-200">Clear</button>
          </div>
        </div>
      )}

      {viewMode === 'list' && selectableContent.length > 0 && (
        <div className="bg-white border border-gray-200 rounded-t-lg px-4 py-2 flex items-center gap-4">
          <input type="checkbox" checked={allSelected} onChange={toggleSelectAll} className="w-4 h-4 text-ocean-600 border-gray-300 rounded focus:ring-ocean-500 cursor-pointer" />
          <span className="text-sm text-gray-600">Select all {selectableContent.length} selectable items</span>
        </div>
      )}

      {loading ? (
        <div className={viewMode === 'grid' ? 'grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4' : 'space-y-2'}>
          {[1, 2, 3, 4, 5, 6, 7, 8].map(i => (
            <div key={i} className={`${viewMode === 'grid' ? 'rounded-lg border border-[var(--fc-border-soft)] p-4' : 'border-b border-[var(--fc-border-soft)] py-3'} animate-pulse`}>
              <div className="h-4 bg-[var(--fc-border-soft)] rounded w-3/4 mb-2"></div>
              <div className="h-3 bg-[var(--fc-border-soft)] rounded w-full mb-2"></div>
              <div className="h-3 bg-[var(--fc-border-soft)] rounded w-2/3"></div>
            </div>
          ))}
        </div>
      ) : error ? (
        <div className="bg-red-50 p-4 rounded-md">
          <div className="flex">
            <ExclamationTriangleIcon className="h-6 w-6 text-red-400" />
            <div className="ml-3">
              <h3 className="text-lg font-semibold text-red-800">Failed to Load Content</h3>
              <p className="mt-2 text-md text-red-700">{error}</p>
            </div>
          </div>
        </div>
      ) : filteredContent.length === 0 ? (
        <div className="text-center py-12 bg-gray-50 rounded-lg">
          <CheckCircleIcon className="mx-auto h-12 w-12 text-green-500" />
          <h3 className="mt-2 text-lg font-medium text-gray-900">Queue Clear!</h3>
          <p className="mt-1 text-sm text-gray-500">There is no content awaiting moderation.</p>
        </div>
      ) : viewMode === 'grid' ? (
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4" role="grid" aria-label="Content approval grid">
          {filteredContent.map(renderGridItem)}
        </div>
      ) : (
        <div className="bg-white shadow overflow-hidden sm:rounded-md">
          <ul className="divide-y divide-gray-200">
            {filteredContent.map(renderListItem)}
          </ul>
        </div>
      )}

      {/* Load More Groups button — only visible when groups filter is active and more groups exist */}
      {hasMoreGroups && (filter === 'all' || filter === 'group') && (
        <div className="mt-4 flex justify-center">
          <button
            onClick={loadMoreGroups}
            disabled={loadingMoreGroups}
            className="inline-flex items-center gap-2 px-4 py-2 text-sm font-medium text-gray-700 bg-white border border-gray-300 rounded-lg hover:bg-gray-50 disabled:opacity-50 transition-colors"
          >
            {loadingMoreGroups ? (
              <><ArrowPathIcon className="w-4 h-4 animate-spin" /> Loading more…</>
            ) : (
              <><ListBulletIcon className="w-4 h-4" /> Load more groups</>
            )}
          </button>
        </div>
      )}

      <ContentDetailsModal item={selectedItem} isOpen={isModalOpen} onClose={() => setIsModalOpen(false)} />

      {confirmProps && (
        <ConfirmationDialog {...confirmProps}>
          {renderConfirmBody()}
        </ConfirmationDialog>
      )}
    </div>
  );
};

export default ContentApproval;

