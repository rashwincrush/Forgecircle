import React, { useState, useEffect } from 'react';
import { useAuth } from '../contexts/AuthContext';
import { usePermissions } from '../hooks/usePermissions';
import { useFeatureFlag } from '../hooks/useFeatureFlag';
import { supabase } from '../utils/supabase';
import {
  useAllAlumniGivingItems,
  useCreateAlumniGivingItem,
  useCreateAlumniGivingItemLink,
  useUpdateAlumniGivingItemStatus,
  useAlumniGivingAdminQueue,
  useVerifyAlumniGivingContribution,
  useConfirmAlumniGivingContribution,
  useInventoryLegacyAlumniGivingData,
  useValidateBackfillStatus,
  useBackfillLegacyEventPayments,
  useBackfillLegacyGroupCampaigns,
  useExportAlumniGivingAuditEvents,
  useExportAlumniGivingAnalytics,
  contributionStatusLabels,
  contributionStatusColors,
  itemPurposeTypeLabels,
  itemStatusLabels,
} from '../hooks/useAlumniGiving';
import { toast } from 'react-hot-toast';
import {
  CheckCircle, XCircle, Ban, ClipboardCheck, Loader2, AlertTriangle, EyeOff, Plus,
  Link as LinkIcon,
} from 'lucide-react';
import useDataActionGuard from '../hooks/useDataActionGuard';

const statusFilters = [
  { key: '', label: 'All Queued' },
  { key: 'payment_submitted', label: 'Payment Submitted' },
  { key: 'admin_verified', label: 'Admin Verified' },
];

const decisionButtons = [
  { key: 'verify', label: 'Verify', icon: CheckCircle, color: 'bg-green-600 hover:bg-green-700 text-white', requiresNotes: false },
  { key: 'reject', label: 'Reject', icon: XCircle, color: 'bg-red-600 hover:bg-red-700 text-white', requiresNotes: true },
  { key: 'cancel', label: 'Cancel', icon: Ban, color: 'bg-gray-600 hover:bg-gray-700 text-white', requiresNotes: true },
  { key: 'refund', label: 'Refund', icon: Ban, color: 'bg-slate-600 hover:bg-slate-700 text-white', requiresNotes: true },
];

const HIGH_VALUE_THRESHOLD = 10000;

const tabs = [
  { key: 'items', label: 'Contribution Items' },
  { key: 'queue', label: 'Verification Queue' },
  { key: 'backfill', label: 'Backfill Readiness' },
];

const purposeOptions = [
  { value: 'event_fee', label: 'Event Fee' },
  { value: 'group_campaign', label: 'Group Campaign' },
  { value: 'chapter_fund', label: 'Chapter Fund' },
  { value: 'batch_gift', label: 'Batch Gift' },
  { value: 'department_project', label: 'Department Project' },
  { value: 'institution_general', label: 'Institution General' },
];

const paymentModeOptions = [
  { value: 'none', label: 'None' },
  { value: 'manual', label: 'Manual' },
  // NOTE: 'mock' payment mode is intentionally excluded from this array so it
  // never leaks into production. It is rendered conditionally below via
  // process.env.NODE_ENV !== 'production'.
];

const transitionableStatus = {
  draft: ['active', 'admin_review', 'rejected', 'cancelled'],
  admin_review: ['active', 'rejected', 'cancelled'],
  active: ['paused', 'completed', 'cancelled'],
  paused: ['active', 'cancelled'],
};

export default function AdminAlumniGivingPage() {
  const { user } = useAuth();
  const { isAdmin: isAdminUser } = usePermissions();
  const { canExport, blockReason } = useDataActionGuard();
  const canAccess = isAdminUser;
  const hubEnabled = useFeatureFlag('alumni_giving_enabled');
  const auditExportEnabled = useFeatureFlag('alumni_giving_audit_siem_export_enabled');
  const analyticsExportEnabled = useFeatureFlag('alumni_giving_analytics_export_enabled');
  const currentUserId = user?.id;

  const [activeTab, setActiveTab] = useState('items');

  // Items tab
  const { data: items, isLoading: itemsLoading, refetch: refetchItems } = useAllAlumniGivingItems();
  const createItemMutation = useCreateAlumniGivingItem();
  const updateStatusMutation = useUpdateAlumniGivingItemStatus();
  const createLinkMutation = useCreateAlumniGivingItemLink();

  const [showCreate, setShowCreate] = useState(false);
  const [showLink, setShowLink] = useState(false);
  const [linkItem, setLinkItem] = useState(null);
  const [events, setEvents] = useState([]);
  const [groups, setGroups] = useState([]);
  const [eventsLoading, setEventsLoading] = useState(false);
  const [groupsLoading, setGroupsLoading] = useState(false);

  const [createForm, setCreateForm] = useState({
    title: '', description: '', purposeType: 'institution_general', goalAmount: '', currency: 'INR',
    paymentMode: 'manual', manualInstructions: '', referenceLabel: 'Transaction Reference / UTR',
    requiresProof: true, allowAnonymous: false, complianceDisclaimer: '', startsAt: '', endsAt: '',
  });

  const [linkForm, setLinkForm] = useState({
    linkType: 'event', linkedEntityId: '', isPrimary: false, displayContext: 'full',
  });

  // Queue tab
  const [statusFilter, setStatusFilter] = useState('');
  const [actionContrib, setActionContrib] = useState(null);
  const [actionDecision, setActionDecision] = useState('');
  const [actionNotes, setActionNotes] = useState('');
  const [actionLoading, setActionLoading] = useState(false);

  const { data: queue, isLoading: queueLoading } = useAlumniGivingAdminQueue(statusFilter || undefined);
  const verifyMutation = useVerifyAlumniGivingContribution();
  const confirmMutation = useConfirmAlumniGivingContribution();
  const exportMutation = useExportAlumniGivingAuditEvents();
  const [exportResult, setExportResult] = useState(null);
  const analyticsExportMutation = useExportAlumniGivingAnalytics();
  const [analyticsExportResult, setAnalyticsExportResult] = useState(null);

  useEffect(() => {
    if (!canAccess || !showLink) return;
    const fetchData = async () => {
      setEventsLoading(true);
      setGroupsLoading(true);
      try {
        const [{ data: ev }, { data: gr }] = await Promise.all([
          supabase.from('events').select('id, title, start_date').eq('is_archived', false).order('start_date', { ascending: false }).limit(100),
          supabase.schema('public').from('groups').select('id, name').eq('is_archived', false).order('created_at', { ascending: false }).limit(100),
        ]);
        setEvents(ev || []);
        setGroups(gr || []);
      } catch (err) {
        toast.error('Failed to load events/groups');
      } finally {
        setEventsLoading(false);
        setGroupsLoading(false);
      }
    };
    fetchData();
  }, [canAccess, showLink]);

  // High-value contribution alert
  useEffect(() => {
    if (!queue || queue.length === 0) return;
    const highValueCount = queue.filter((c) => parseFloat(c.amount) >= HIGH_VALUE_THRESHOLD).length;
    if (highValueCount > 0) {
      toast(
        `${highValueCount} high-value contribution(s) in queue (>= ₹${HIGH_VALUE_THRESHOLD}). Review carefully.`,
        { icon: '⚠️', duration: 5000 }
      );
    }
  }, [queue]);

  if (!canAccess) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-12 text-center">
        <h2 className="text-xl font-bold text-red-600">Access Denied</h2>
        <p className="text-gray-600 mt-2">You do not have permission to view this page.</p>
      </div>
    );
  }

  if (!hubEnabled) {
    return (
      <div className="max-w-6xl mx-auto px-4 py-10">
        <h1 className="text-2xl font-bold text-gray-900 mb-4">Contributions — Admin</h1>
        <div className="bg-gray-50 border border-gray-200 rounded-lg p-6 text-center">
          <p className="text-gray-600">The Contributions hub is not enabled yet.</p>
        </div>
      </div>
    );
  }

  const handleCreate = async (e) => {
    e.preventDefault();
    try {
      await createItemMutation.mutateAsync({
        title: createForm.title.trim(),
        description: createForm.description.trim() || null,
        purposeType: createForm.purposeType,
        goalAmount: createForm.goalAmount ? parseFloat(createForm.goalAmount) : null,
        currency: createForm.currency,
        paymentMode: createForm.paymentMode,
        manualInstructions: createForm.manualInstructions.trim() || null,
        referenceLabel: createForm.referenceLabel.trim() || null,
        requiresProof: createForm.requiresProof,
        allowAnonymous: createForm.allowAnonymous,
        complianceDisclaimer: createForm.complianceDisclaimer.trim() || null,
        startsAt: createForm.startsAt || null,
        endsAt: createForm.endsAt || null,
      });
      toast.success('Giving item created as draft.');
      setShowCreate(false);
      setCreateForm({
        title: '', description: '', purposeType: 'institution_general', goalAmount: '', currency: 'INR',
        paymentMode: 'manual', manualInstructions: '', referenceLabel: 'Transaction Reference / UTR',
        requiresProof: true, allowAnonymous: false, complianceDisclaimer: '', startsAt: '', endsAt: '',
      });
      refetchItems();
    } catch (err) {
      toast.error(err?.message || 'Failed to create item');
    }
  };

  const openLinkModal = (item) => {
    setLinkItem(item);
    setShowLink(true);
    setLinkForm({ linkType: 'event', linkedEntityId: '', isPrimary: false, displayContext: 'full' });
  };

  const handleLink = async (e) => {
    e.preventDefault();
    if (!linkItem || !linkForm.linkedEntityId) {
      toast.error('Please select an entity to link');
      return;
    }
    try {
      await createLinkMutation.mutateAsync({
        givingItemId: linkItem.id,
        linkType: linkForm.linkType,
        linkedEntityId: linkForm.linkedEntityId,
        isPrimary: linkForm.isPrimary,
        displayContext: linkForm.displayContext,
      });
      toast.success('Link created successfully.');
      setShowLink(false);
      setLinkItem(null);
      refetchItems();
    } catch (err) {
      toast.error(err?.message || 'Failed to create link');
    }
  };

  const handleStatusChange = async (itemId, newStatus) => {
    try {
      await updateStatusMutation.mutateAsync({ itemId, newStatus });
      toast.success('Item status updated to ' + (itemStatusLabels[newStatus] || newStatus) + '.');
    } catch (err) {
      toast.error(err?.message || 'Failed to update status');
    }
  };

  const openActionModal = (contrib, decision) => {
    setActionContrib(contrib);
    setActionDecision(decision);
    setActionNotes('');
  };

  const closeActionModal = () => {
    setActionContrib(null);
    setActionDecision('');
    setActionNotes('');
  };

  const handleExportAudit = async () => {
    try {
      const data = await exportMutation.mutateAsync({ limit: 5000 });
      setExportResult(data);
      toast.success(`Exported ${data?.length || 0} audit events.`);
    } catch (err) {
      toast.error(err?.message || 'Export failed');
    }
  };

  const handleExportAnalytics = async () => {
    try {
      const data = await analyticsExportMutation.mutateAsync({ limit: 1000 });
      setAnalyticsExportResult(data);
      toast.success(`Exported analytics for ${(data?.length || 0) - 1} campaign(s).`);
    } catch (err) {
      toast.error(err?.message || 'Analytics export failed');
    }
  };

  const handleConfirmAction = async () => {
    if (!actionContrib || !actionDecision) return;
    const decisionConfig = decisionButtons.find((d) => d.key === actionDecision);
    if (decisionConfig?.requiresNotes && (!actionNotes || !actionNotes.trim())) {
      toast.error('Notes are required for this action');
      return;
    }
    setActionLoading(true);
    try {
      if (actionDecision === 'confirm') {
        const result = await confirmMutation.mutateAsync({
          contributionId: actionContrib.contribution_id,
        });
        if (result === null) {
          toast.error('You cannot confirm your own contribution.');
          setActionLoading(false);
          return;
        }
        toast.success('Contribution confirmed.');
      } else {
        const result = await verifyMutation.mutateAsync({
          contributionId: actionContrib.contribution_id,
          decision: actionDecision,
          notes: actionNotes.trim() || null,
        });
        if (result === null) {
          toast.error('You cannot verify your own contribution.');
          setActionLoading(false);
          return;
        }
        toast.success('Contribution ' + actionDecision + 'd.');
      }
      closeActionModal();
    } catch (err) {
      toast.error(err?.message || 'Action failed. Please try again.');
    } finally {
      setActionLoading(false);
    }
  };

  return (
    <div className="max-w-6xl mx-auto px-4 py-8">
      <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-4 mb-6">
        <div>
          <h1 className="text-2xl font-bold text-gray-900">Giving & Contributions — Admin</h1>
          <p className="text-gray-600 mt-1">Manage giving items, links, and verify contributions.</p>
        </div>
      </div>

      <div className="bg-slate-50 border border-slate-200 rounded-lg p-4 mb-6 flex items-start gap-3">
        <AlertTriangle className="w-5 h-5 text-slate-600 flex-shrink-0 mt-0.5" />
        <div className="text-sm text-slate-800">
          <p className="font-medium mb-1">Compliance Notice</p>
          <p>
            Contributions are institution/community records inside ForgeCircle. Tax benefit, 80G, FCRA,
            foreign contribution, and official contribution receipt support are disabled unless separately
            enabled and legally approved by the institution.
          </p>
        </div>
      </div>

      <div className="flex items-center gap-1 mb-6 border-b" role="tablist" aria-label="Admin giving tabs">
        {tabs.map((tab) => (
          <button
            key={tab.key}
            onClick={() => setActiveTab(tab.key)}
            className={'px-4 py-2 text-sm font-medium border-b-2 transition-colors ' + (activeTab === tab.key ? 'border-blue-600 text-blue-600' : 'border-transparent text-gray-500 hover:text-gray-700')}
            role="tab"
            aria-selected={activeTab === tab.key}
            aria-controls={`tab-panel-${tab.key}`}
            id={`tab-${tab.key}`}
          >
            {tab.label}
          </button>
        ))}
      </div>

      {activeTab === 'items' && (
        <div>
          <div className="flex items-center justify-between mb-4">
            <h2 className="text-lg font-semibold text-gray-900">Giving Items</h2>
            <button
              onClick={() => setShowCreate(true)}
              className="inline-flex items-center gap-1.5 px-4 py-2 text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 rounded-lg transition-colors"
              aria-label="Create new giving item"
              data-testid="create-item-btn"
            >
              <Plus className="w-4 h-4" />
              Create Item
            </button>
          </div>

          {showCreate && (
            <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
              <div className="bg-white rounded-xl shadow-xl w-full max-w-lg max-h-[90vh] overflow-y-auto p-6">
                <h4 className="text-lg font-bold mb-4">Create Giving Item</h4>
                <form onSubmit={handleCreate} className="space-y-4">
                  <div>
                    <label htmlFor="create-item-title" className="block text-sm font-medium text-gray-700 mb-1">Title *</label>
                    <input
                      id="create-item-title"
                      required
                      value={createForm.title}
                      onChange={(e) => setCreateForm((f) => ({ ...f, title: e.target.value }))}
                      className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                      placeholder="e.g., Annual Alumni Scholarship Fund"
                    />
                  </div>
                  <div>
                    <label htmlFor="create-item-description" className="block text-sm font-medium text-gray-700 mb-1">Description</label>
                    <textarea
                      id="create-item-description"
                      rows={3}
                      value={createForm.description}
                      onChange={(e) => setCreateForm((f) => ({ ...f, description: e.target.value }))}
                      className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                      placeholder="What is this giving item for?"
                    />
                  </div>
                  <div className="grid grid-cols-2 gap-4">
                    <div>
                      <label className="block text-sm font-medium text-gray-700 mb-1">Purpose Type</label>
                      <select
                        value={createForm.purposeType}
                        onChange={(e) => setCreateForm((f) => ({ ...f, purposeType: e.target.value }))}
                        className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                      >
                        {purposeOptions.map((o) => (
                          <option key={o.value} value={o.value}>{o.label}</option>
                        ))}
                      </select>
                    </div>
                    <div>
                      <label className="block text-sm font-medium text-gray-700 mb-1">Payment Mode</label>
                      <select
                        value={createForm.paymentMode}
                        onChange={(e) => setCreateForm((f) => ({ ...f, paymentMode: e.target.value }))}
                        className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                      >
                        {paymentModeOptions.map((o) => (
                          <option key={o.value} value={o.value}>{o.label}</option>
                        ))}
                        {process.env.NODE_ENV !== 'production' && (
                          <option value="mock">Mock (Test Only)</option>
                        )}
                      </select>
                    </div>
                  </div>
                  <div className="grid grid-cols-2 gap-4">
                    <div>
                      <label className="block text-sm font-medium text-gray-700 mb-1">Goal Amount</label>
                      <input
                        type="number"
                        min="0"
                        step="0.01"
                        value={createForm.goalAmount}
                        onChange={(e) => setCreateForm((f) => ({ ...f, goalAmount: e.target.value }))}
                        className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                        placeholder="Optional"
                      />
                    </div>
                    <div>
                      <label className="block text-sm font-medium text-gray-700 mb-1">Currency</label>
                      <input
                        value={createForm.currency}
                        onChange={(e) => setCreateForm((f) => ({ ...f, currency: e.target.value }))}
                        className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                      />
                    </div>
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">Manual Instructions</label>
                    <textarea
                      rows={2}
                      value={createForm.manualInstructions}
                      onChange={(e) => setCreateForm((f) => ({ ...f, manualInstructions: e.target.value }))}
                      className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 text-sm"
                      placeholder="Instructions shown to contributors (e.g., bank transfer details)"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">Reference Label</label>
                    <input
                      value={createForm.referenceLabel}
                      onChange={(e) => setCreateForm((f) => ({ ...f, referenceLabel: e.target.value }))}
                      className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 text-sm"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">Compliance Disclaimer</label>
                    <textarea
                      rows={2}
                      value={createForm.complianceDisclaimer}
                      onChange={(e) => setCreateForm((f) => ({ ...f, complianceDisclaimer: e.target.value }))}
                      className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 text-sm"
                      placeholder="Leave empty to use default disclaimer"
                    />
                  </div>
                  <div className="grid grid-cols-2 gap-4">
                    <div>
                      <label className="block text-sm font-medium text-gray-700 mb-1">Starts At</label>
                      <input
                        type="datetime-local"
                        value={createForm.startsAt}
                        onChange={(e) => setCreateForm((f) => ({ ...f, startsAt: e.target.value }))}
                        className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                      />
                    </div>
                    <div>
                      <label className="block text-sm font-medium text-gray-700 mb-1">Ends At</label>
                      <input
                        type="datetime-local"
                        value={createForm.endsAt}
                        onChange={(e) => setCreateForm((f) => ({ ...f, endsAt: e.target.value }))}
                        className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                      />
                    </div>
                  </div>
                  <div className="flex items-center gap-4">
                    <label className="flex items-center gap-2 text-sm text-gray-700">
                      <input
                        type="checkbox"
                        checked={createForm.requiresProof}
                        onChange={(e) => setCreateForm((f) => ({ ...f, requiresProof: e.target.checked }))}
                        className="w-4 h-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
                      />
                      Requires Proof
                    </label>
                    <label className="flex items-center gap-2 text-sm text-gray-700">
                      <input
                        type="checkbox"
                        checked={createForm.allowAnonymous}
                        onChange={(e) => setCreateForm((f) => ({ ...f, allowAnonymous: e.target.checked }))}
                        className="w-4 h-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
                      />
                      Allow Anonymous
                    </label>
                  </div>
                  <div className="flex gap-3 pt-2">
                    <button
                      type="button"
                      onClick={() => setShowCreate(false)}
                      className="flex-1 px-4 py-2 text-sm font-medium text-gray-700 bg-gray-100 hover:bg-gray-200 rounded-lg transition-colors"
                    >
                      Cancel
                    </button>
                    <button
                      type="submit"
                      disabled={createItemMutation.isPending || !createForm.title.trim()}
                      className="flex-1 px-4 py-2 text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 rounded-lg transition-colors disabled:opacity-50"
                    >
                      {createItemMutation.isPending ? 'Creating...' : 'Create Draft'}
                    </button>
                  </div>
                </form>
              </div>
            </div>
          )}

          {showLink && linkItem && (
            <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
              <div className="bg-white rounded-xl shadow-xl w-full max-w-md p-6">
                <h4 className="text-lg font-bold mb-2">Link Giving Item</h4>
                <p className="text-sm text-gray-600 mb-4">Link <strong>{linkItem.title}</strong> to an event or group.</p>
                <form onSubmit={handleLink} className="space-y-4">
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">Link Type</label>
                    <select
                      value={linkForm.linkType}
                      onChange={(e) => setLinkForm((f) => ({ ...f, linkType: e.target.value, linkedEntityId: '' }))}
                      className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                    >
                      <option value="event">Event</option>
                      <option value="group">Group</option>
                    </select>
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">
                      {linkForm.linkType === 'event' ? 'Event' : 'Group'} *
                    </label>
                    <select
                      required
                      value={linkForm.linkedEntityId}
                      onChange={(e) => setLinkForm((f) => ({ ...f, linkedEntityId: e.target.value }))}
                      className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500"
                    >
                      <option value="">Select...</option>
                      {linkForm.linkType === 'event'
                        ? events.map((ev) => (
                            <option key={ev.id} value={ev.id}>
                              {ev.title} {ev.start_date ? '(' + new Date(ev.start_date).toLocaleDateString() + ')' : ''}
                            </option>
                          ))
                        : groups.map((gr) => (
                            <option key={gr.id} value={gr.id}>
                              {gr.name}
                            </option>
                          ))}
                    </select>
                    {linkForm.linkType === 'event' && eventsLoading && <p className="text-xs text-gray-500 mt-1">Loading events...</p>}
                    {linkForm.linkType === 'group' && groupsLoading && <p className="text-xs text-gray-500 mt-1">Loading groups...</p>}
                  </div>
                  <div className="flex items-center gap-4">
                    <label className="flex items-center gap-2 text-sm text-gray-700">
                      <input
                        type="checkbox"
                        checked={linkForm.isPrimary}
                        onChange={(e) => setLinkForm((f) => ({ ...f, isPrimary: e.target.checked }))}
                        className="w-4 h-4 text-blue-600 border-gray-300 rounded focus:ring-blue-500"
                      />
                      Primary Link
                    </label>
                  </div>
                  <div className="flex gap-3 pt-2">
                    <button
                      type="button"
                      onClick={() => setShowLink(false)}
                      className="flex-1 px-4 py-2 text-sm font-medium text-gray-700 bg-gray-100 hover:bg-gray-200 rounded-lg transition-colors"
                    >
                      Cancel
                    </button>
                    <button
                      type="submit"
                      disabled={createLinkMutation.isPending || !linkForm.linkedEntityId}
                      className="flex-1 px-4 py-2 text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 rounded-lg transition-colors disabled:opacity-50"
                    >
                      {createLinkMutation.isPending ? 'Linking...' : 'Create Link'}
                    </button>
                  </div>
                </form>
              </div>
            </div>
          )}

          {itemsLoading ? (
            <div className="text-center py-12 text-gray-500">Loading items...</div>
          ) : !items || items.length === 0 ? (
            <div className="bg-white rounded-lg border shadow-sm p-8 text-center">
              <p className="text-gray-600">No giving items found.</p>
              <p className="text-sm text-gray-500 mt-1">Create your first giving item to get started.</p>
            </div>
          ) : (
            <div className="bg-white rounded-lg border shadow-sm overflow-hidden">
              <div className="overflow-x-auto">
                <table className="min-w-full divide-y divide-gray-200">
                  <thead className="bg-gray-50">
                    <tr>
                      <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Title</th>
                      <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Purpose</th>
                      <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Status</th>
                      <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Goal</th>
                      <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Raised</th>
                      <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Contributors</th>
                      <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Links</th>
                      <th className="px-4 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">Actions</th>
                    </tr>
                  </thead>
                  <tbody className="bg-white divide-y divide-gray-200">
                    {items.map((item) => {
                      const transitions = transitionableStatus[item.status] || [];
                      return (
                        <tr key={item.id} className="hover:bg-gray-50">
                          <td className="px-4 py-3">
                            <p className="text-sm font-medium text-gray-900">{item.title}</p>
                            <p className="text-xs text-gray-500">{item.currency} · {item.payment_mode}</p>
                          </td>
                          <td className="px-4 py-3 text-sm text-gray-600">
                            {itemPurposeTypeLabels[item.purpose_type] || item.purpose_type}
                          </td>
                          <td className="px-4 py-3">
                            <span className="inline-flex items-center gap-1 text-xs font-medium px-2 py-1 rounded-full bg-gray-100 text-gray-800">
                              {itemStatusLabels[item.status] || item.status}
                            </span>
                          </td>
                          <td className="px-4 py-3 text-sm text-gray-900">
                            {item.goal_amount ? (item.currency === 'INR' ? '₹' : item.currency) + ' ' + item.goal_amount : '—'}
                          </td>
                          <td className="px-4 py-3 text-sm text-gray-900">
                            {item.currency === 'INR' ? '₹' : item.currency} {item.total_raised || 0}
                          </td>
                          <td className="px-4 py-3 text-sm text-gray-600">
                            {item.verified_contributor_count || 0}
                          </td>
                          <td className="px-4 py-3 text-sm text-gray-600">
                            {item.link_count || 0}
                          </td>
                          <td className="px-4 py-3 text-right">
                            <div className="flex items-center justify-end gap-2 flex-wrap">
                              {transitions.length > 0 && (
                                <select
                                  value=""
                                  onChange={(e) => {
                                    if (e.target.value) handleStatusChange(item.id, e.target.value);
                                    e.target.value = '';
                                  }}
                                  className="text-xs px-2 py-1 border border-gray-300 rounded focus:outline-none focus:ring-1 focus:ring-blue-500"
                                >
                                  <option value="">Change status...</option>
                                  {transitions.map((s) => (
                                    <option key={s} value={s}>{itemStatusLabels[s] || s}</option>
                                  ))}
                                </select>
                              )}
                              <button
                                onClick={() => openLinkModal(item)}
                                className="inline-flex items-center gap-1 text-xs font-medium px-2 py-1 rounded bg-blue-50 text-blue-700 hover:bg-blue-100"
                              >
                                <LinkIcon className="w-3 h-3" />
                                Link
                              </button>
                            </div>
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            </div>
          )}
        </div>
      )}

      {activeTab === 'queue' && (
        <div>
          <div className="flex flex-wrap items-center gap-3 mb-6">
            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="px-3 py-2 border border-gray-300 rounded-lg text-sm focus:outline-none focus:ring-2 focus:ring-blue-500"
              aria-label="Filter queue by status"
            >
              {statusFilters.map((f) => (
                <option key={f.key} value={f.key}>{f.label}</option>
              ))}
            </select>
          </div>

          {queueLoading ? (
            <div className="text-center py-12 text-gray-500" aria-live="polite" aria-busy="true" role="status" data-testid="queue-loading">Loading queue...</div>
          ) : !queue || queue.length === 0 ? (
            <div className="text-center py-12 text-gray-500 bg-gray-50 rounded-lg border" data-testid="queue-empty">
              <ClipboardCheck className="w-10 h-10 text-gray-400 mx-auto mb-3" aria-hidden="true" />
              <p>No contributions in the queue.</p>
              <p className="text-sm mt-1">All caught up!</p>
            </div>
          ) : (
            <div className="bg-white rounded-lg border shadow-sm overflow-hidden" data-testid="admin-queue-table">
              <div className="overflow-x-auto">
                <table className="min-w-full divide-y divide-gray-200">
                  <thead className="bg-gray-50">
                    <tr>
                      <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Item</th>
                      <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Contributor</th>
                      <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Amount</th>
                      <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Status</th>
                      <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Reference</th>
                      <th scope="col" className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Submitted</th>
                      <th scope="col" className="px-4 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">Actions</th>
                    </tr>
                  </thead>
                  <tbody className="bg-white divide-y divide-gray-200">
                    {queue.map((c) => {
                      const statusLabel = contributionStatusLabels[c.status] || c.status;
                      const statusClass = contributionStatusColors[c.status] || 'bg-gray-100 text-gray-800';
                      const isOwn = c.contributor_id === currentUserId;
                      return (
                        <tr key={c.contribution_id} className="hover:bg-gray-50">
                          <td className="px-4 py-3">
                            <p className="text-sm font-medium text-gray-900">{c.item_title}</p>
                            <p className="text-xs text-gray-500">
                              {itemPurposeTypeLabels[c.item_purpose_type] || c.item_purpose_type}
                            </p>
                          </td>
                          <td className="px-4 py-3">
                            <p className="text-sm text-gray-900">
                              {c.is_anonymous ? (
                                <span className="inline-flex items-center gap-1 text-gray-500">
                                  <EyeOff className="w-3 h-3" /> Anonymous
                                </span>
                              ) : (
                                c.contributor_name || 'Unknown'
                              )}
                            </p>
                            {!c.is_anonymous && c.contributor_email && (
                              <p className="text-xs text-gray-500">{c.contributor_email}</p>
                            )}
                          </td>
                          <td className="px-4 py-3 text-sm text-gray-900">
                            <span className="flex items-center gap-1.5">
                              {c.currency === 'INR' ? '₹' : c.currency} {c.amount}
                              {parseFloat(c.amount) >= HIGH_VALUE_THRESHOLD && (
                                <span className="inline-flex items-center text-xs font-medium px-1.5 py-0.5 rounded bg-slate-50 text-slate-700 border border-slate-200" aria-label="High value contribution">
                                  High Value
                                </span>
                              )}
                            </span>
                          </td>
                          <td className="px-4 py-3">
                            <span className={statusClass}>
                              {statusLabel}
                            </span>
                          </td>
                          <td className="px-4 py-3 text-sm text-gray-600 max-w-xs truncate">
                            {c.proof_reference || '—'}
                          </td>
                          <td className="px-4 py-3 text-sm text-gray-500">
                            {c.submitted_at ? new Date(c.submitted_at).toLocaleDateString() : '—'}
                          </td>
                          <td className="px-4 py-3 text-right">
                            <div className="flex items-center justify-end gap-2">
                              {c.status === 'payment_submitted' && (
                                <>
                                  <button
                                    onClick={() => openActionModal(c, 'verify')}
                                    className="inline-flex items-center gap-1 text-xs font-medium px-2 py-1 rounded bg-green-50 text-green-700 hover:bg-green-100"
                                    disabled={isOwn}
                                  >
                                    <CheckCircle className="w-3 h-3" />
                                    Verify
                                  </button>
                                  <button
                                    onClick={() => openActionModal(c, 'reject')}
                                    className="inline-flex items-center gap-1 text-xs font-medium px-2 py-1 rounded bg-red-50 text-red-700 hover:bg-red-100"
                                    disabled={isOwn}
                                  >
                                    <XCircle className="w-3 h-3" />
                                    Reject
                                  </button>
                                  <button
                                    onClick={() => openActionModal(c, 'cancel')}
                                    className="inline-flex items-center gap-1 text-xs font-medium px-2 py-1 rounded bg-gray-50 text-gray-700 hover:bg-gray-100"
                                    disabled={isOwn}
                                  >
                                    <Ban className="w-3 h-3" />
                                    Cancel
                                  </button>
                                </>
                              )}
                              {c.status === 'admin_verified' && (
                                <>
                                  <button
                                    onClick={() => openActionModal(c, 'confirm')}
                                    className="inline-flex items-center gap-1 text-xs font-medium px-2 py-1 rounded bg-blue-50 text-blue-700 hover:bg-blue-100"
                                    disabled={isOwn}
                                  >
                                    <ClipboardCheck className="w-3 h-3" />
                                    Confirm
                                  </button>
                                  <button
                                    onClick={() => openActionModal(c, 'cancel')}
                                    className="inline-flex items-center gap-1 text-xs font-medium px-2 py-1 rounded bg-gray-50 text-gray-700 hover:bg-gray-100"
                                    disabled={isOwn}
                                  >
                                    <Ban className="w-3 h-3" />
                                    Cancel
                                  </button>
                                </>
                              )}
                              {(c.status === 'confirmed' || c.status === 'admin_verified') && (
                                <button
                                  onClick={() => openActionModal(c, 'refund')}
                                  className="inline-flex items-center gap-1 text-xs font-medium px-2 py-1 rounded bg-slate-50 text-slate-700 hover:bg-slate-100"
                                  disabled={isOwn}
                                >
                                  <Ban className="w-3 h-3" />
                                  Refund
                                </button>
                              )}
                            </div>
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            </div>
          )}

          {actionContrib && (
            <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
              <div className="bg-white rounded-lg shadow-xl max-w-md w-full p-6">
                <h3 className="text-lg font-semibold text-gray-900 mb-2">
                  {actionDecision === 'confirm' ? 'Confirm Contribution' :
                    actionDecision === 'verify' ? 'Verify Contribution' :
                    actionDecision === 'reject' ? 'Reject Contribution' :
                    actionDecision === 'refund' ? 'Refund Contribution' :
                    'Cancel Contribution'}
                </h3>
                <p className="text-sm text-gray-600 mb-4">
                  {actionDecision === 'confirm'
                    ? 'This will mark the contribution as fully confirmed.'
                    : actionDecision === 'verify'
                    ? 'This will mark the contribution as admin verified.'
                    : actionDecision === 'reject'
                    ? 'This will mark the contribution as failed.'
                    : actionDecision === 'refund'
                    ? 'This will mark the contribution as refunded.'
                    : 'This will mark the contribution as cancelled.'}
                </p>
                <div className="bg-gray-50 rounded-lg p-3 mb-4 text-sm space-y-1">
                  <p><span className="text-gray-500">Item:</span> {actionContrib.item_title}</p>
                  <p><span className="text-gray-500">Amount:</span> {actionContrib.currency === 'INR' ? '₹' : actionContrib.currency} {actionContrib.amount}</p>
                  <p><span className="text-gray-500">Reference:</span> {actionContrib.proof_reference || '—'}</p>
                </div>
                <div className="mb-4">
                  <label className="block text-sm font-medium text-gray-700 mb-1">
                    Notes {decisionButtons.find((d) => d.key === actionDecision)?.requiresNotes ? '*' : '(optional)'}
                  </label>
                  <textarea
                    rows={3}
                    value={actionNotes}
                    onChange={(e) => setActionNotes(e.target.value)}
                    className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 text-sm"
                    placeholder="Add notes for this action..."
                  />
                </div>
                <div className="flex items-center justify-end gap-3">
                  <button
                    onClick={closeActionModal}
                    className="px-4 py-2 text-sm font-medium text-gray-700 bg-gray-100 rounded-lg hover:bg-gray-200"
                  >
                    Cancel
                  </button>
                  <button
                    onClick={handleConfirmAction}
                    disabled={actionLoading}
                    className="inline-flex items-center gap-2 px-4 py-2 text-sm font-medium text-white bg-blue-600 rounded-lg hover:bg-blue-700 disabled:opacity-50"
                  >
                    {actionLoading && <Loader2 className="w-4 h-4 animate-spin" />}
                    Confirm
                  </button>
                </div>
              </div>
            </div>
          )}
        </div>
      )}

      {activeTab === 'backfill' && (
        <BackfillReadinessTab />
      )}

      {/* Enterprise Audit Export */}
      {auditExportEnabled && (
        <div className="bg-white rounded-lg border shadow-sm p-6 mt-6">
          <h3 className="text-base font-semibold text-gray-900 mb-2">Enterprise Audit Export</h3>
          <p className="text-sm text-gray-600 mb-4">
            Export Contributions audit events for SIEM integration or compliance review.
          </p>
          <div className="flex flex-wrap gap-3">
            <button
              onClick={canExport ? handleExportAudit : undefined}
              disabled={exportMutation.isPending || !canExport}
              title={!canExport ? blockReason : ''}
              className="px-4 py-2 text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 rounded-lg disabled:opacity-50"
            >
              {exportMutation.isPending ? <Loader2 className="w-4 h-4 animate-spin inline mr-1" /> : null}
              Export Audit Events
            </button>
            {exportResult && (
              <button
                onClick={() => {
                  const blob = new Blob([JSON.stringify(exportResult, null, 2)], { type: 'application/json' });
                  const url = URL.createObjectURL(blob);
                  const a = document.createElement('a');
                  a.href = url;
                  a.download = `alumni-giving-audit-${new Date().toISOString().slice(0, 10)}.json`;
                  a.click();
                  URL.revokeObjectURL(url);
                }}
                className="px-4 py-2 text-sm font-medium text-indigo-700 bg-indigo-50 hover:bg-indigo-100 rounded-lg"
              >
                Download JSON
              </button>
            )}
          </div>
          {exportResult && (
            <div className="mt-4 bg-gray-50 rounded-lg p-4 text-sm">
              <p className="font-medium text-gray-900">Exported {exportResult.length} event(s)</p>
            </div>
          )}
        </div>
      )}

      {/* Enterprise Analytics Export */}
      {analyticsExportEnabled && (
        <div className="bg-white rounded-lg border shadow-sm p-6 mt-6" data-testid="analytics-export-section">
          <h3 className="text-base font-semibold text-gray-900 mb-2">Enterprise Analytics Export</h3>
          <p className="text-sm text-gray-600 mb-4">
            Export campaign-level analytics including total raised, contributor counts, conversion rates, and status breakdowns.
          </p>
          <div className="flex flex-wrap gap-3">
            <button
              onClick={canExport ? handleExportAnalytics : undefined}
              disabled={analyticsExportMutation.isPending || !canExport}
              title={!canExport ? blockReason : ''}
              className="px-4 py-2 text-sm font-medium text-white bg-emerald-600 hover:bg-emerald-700 rounded-lg disabled:opacity-50"
              data-testid="export-analytics-btn"
            >
              {analyticsExportMutation.isPending ? <Loader2 className="w-4 h-4 animate-spin inline mr-1" /> : null}
              Export Analytics
            </button>
            {analyticsExportResult && (
              <button
                onClick={() => {
                  const blob = new Blob([JSON.stringify(analyticsExportResult, null, 2)], { type: 'application/json' });
                  const url = URL.createObjectURL(blob);
                  const a = document.createElement('a');
                  a.href = url;
                  a.download = `alumni-giving-analytics-${new Date().toISOString().slice(0, 10)}.json`;
                  a.click();
                  URL.revokeObjectURL(url);
                }}
                className="px-4 py-2 text-sm font-medium text-emerald-700 bg-emerald-50 hover:bg-emerald-100 rounded-lg"
                data-testid="download-analytics-btn"
              >
                Download JSON
              </button>
            )}
          </div>
          {analyticsExportResult && (
            <div className="mt-4 bg-gray-50 rounded-lg p-4 text-sm">
              <p className="font-medium text-gray-900">
                Exported analytics for {(analyticsExportResult.length || 0) - 1} campaign(s)
              </p>
              {analyticsExportResult.length > 0 && analyticsExportResult[0].is_aggregate && (
                <div className="mt-2 space-y-1 text-gray-700">
                  <p><span className="text-gray-500">Total Raised:</span> {analyticsExportResult[0].currency || 'INR'} {analyticsExportResult[0].total_raised}</p>
                  <p><span className="text-gray-500">Total Contributors:</span> {analyticsExportResult[0].contributor_count}</p>
                  <p><span className="text-gray-500">Avg Contribution:</span> {analyticsExportResult[0].currency || 'INR'} {analyticsExportResult[0].avg_contribution}</p>
                  <p><span className="text-gray-500">Confirmed:</span> {analyticsExportResult[0].confirmed_count} · <span className="text-gray-500">Verified:</span> {analyticsExportResult[0].verified_count} · <span className="text-gray-500">Pending:</span> {analyticsExportResult[0].pending_count}</p>
                </div>
              )}
            </div>
          )}
        </div>
      )}
    </div>
  );
}

// ============================================================================
// Backfill Readiness Tab (P0E)
// ============================================================================

function BackfillReadinessTab() {
  const { data: inventory, isLoading: inventoryLoading, refetch: refetchInventory } = useInventoryLegacyAlumniGivingData();
  const { data: validation, isLoading: validationLoading, refetch: refetchValidation } = useValidateBackfillStatus();
  const backfillEventsMutation = useBackfillLegacyEventPayments();
  const backfillCampaignsMutation = useBackfillLegacyGroupCampaigns();
  const [dryRunResult, setDryRunResult] = useState(null);
  const [dryRunLoading, setDryRunLoading] = useState(false);

  const runDryRun = async (type) => {
    setDryRunLoading(true);
    setDryRunResult(null);
    try {
      const result = type === 'events'
        ? await backfillEventsMutation.mutateAsync(true)
        : await backfillCampaignsMutation.mutateAsync(true);
      setDryRunResult({ type, ...result });
    } catch (err) {
      toast.error(err?.message || 'Dry run failed');
    } finally {
      setDryRunLoading(false);
    }
  };

  return (
    <div className="space-y-6">
      <h2 className="text-lg font-semibold text-gray-900">Backfill Readiness (P0E)</h2>
      <p className="text-sm text-gray-600">
        This panel shows the dry-run inventory of legacy data vs hub data.
        No data is modified unless you explicitly run a real backfill.
      </p>

      {/* Inventory Card */}
      <div className="bg-white rounded-lg border shadow-sm p-6">
        <div className="flex items-center justify-between mb-4">
          <h3 className="text-base font-semibold text-gray-900">Legacy Inventory</h3>
          <button
            onClick={() => { refetchInventory(); refetchValidation(); }}
            className="text-sm text-blue-600 hover:text-blue-700"
          >
            Refresh
          </button>
        </div>
        {inventoryLoading ? (
          <div className="text-center py-8 text-gray-500">Loading inventory...</div>
        ) : inventory ? (
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <div>
              <h4 className="text-sm font-medium text-gray-700 mb-2">Legacy Sources</h4>
              <div className="space-y-1 text-sm">
                <p className="flex justify-between"><span className="text-gray-500">Event Payment Settings</span> <span className="font-medium">{inventory.legacy_sources?.event_payment_settings ?? 0}</span></p>
                <p className="flex justify-between"><span className="text-gray-500">Event Payment Records</span> <span className="font-medium">{inventory.legacy_sources?.event_payment_records ?? 0}</span></p>
                <p className="flex justify-between"><span className="text-gray-500">Group Campaigns</span> <span className="font-medium">{inventory.legacy_sources?.group_campaigns ?? 0}</span></p>
                <p className="flex justify-between"><span className="text-gray-500">Campaign Contributions</span> <span className="font-medium">{inventory.legacy_sources?.campaign_contributions ?? 0}</span></p>
              </div>
            </div>
            <div>
              <h4 className="text-sm font-medium text-gray-700 mb-2">Hub Targets</h4>
              <div className="space-y-1 text-sm">
                <p className="flex justify-between"><span className="text-gray-500">Event Items</span> <span className="font-medium">{inventory.hub_targets?.event_items ?? 0}</span></p>
                <p className="flex justify-between"><span className="text-gray-500">Event Links</span> <span className="font-medium">{inventory.hub_targets?.event_links ?? 0}</span></p>
                <p className="flex justify-between"><span className="text-gray-500">Campaign Items</span> <span className="font-medium">{inventory.hub_targets?.campaign_items ?? 0}</span></p>
                <p className="flex justify-between"><span className="text-gray-500">Campaign Links</span> <span className="font-medium">{inventory.hub_targets?.campaign_links ?? 0}</span></p>
                <p className="flex justify-between"><span className="text-gray-500">Event Contributions</span> <span className="font-medium">{inventory.hub_targets?.event_contributions ?? 0}</span></p>
                <p className="flex justify-between"><span className="text-gray-500">Campaign Contributions</span> <span className="font-medium">{inventory.hub_targets?.campaign_contributions ?? 0}</span></p>
              </div>
            </div>
            <div className="md:col-span-2">
              <h4 className="text-sm font-medium text-gray-700 mb-2">Gaps & Risks</h4>
              <div className="grid grid-cols-2 md:grid-cols-4 gap-3">
                {Object.entries(inventory.gaps || {}).map(([key, value]) => (
                  <div key={key} className={`rounded-lg p-3 text-center ${value > 0 ? 'bg-red-50 border border-red-200' : 'bg-green-50 border border-green-200'}`}>
                    <p className="text-2xl font-bold">{value}</p>
                    <p className="text-xs text-gray-600 capitalize">{key.replace(/_/g, ' ')}</p>
                  </div>
                ))}
              </div>
            </div>
          </div>
        ) : (
          <div className="text-center py-8 text-gray-500">No inventory data available.</div>
        )}
      </div>

      {/* Validation Card */}
      <div className="bg-white rounded-lg border shadow-sm p-6">
        <h3 className="text-base font-semibold text-gray-900 mb-4">Validation Comparison</h3>
        {validationLoading ? (
          <div className="text-center py-8 text-gray-500">Loading validation...</div>
        ) : validation ? (
          <div className="space-y-4">
            <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
              <div className="bg-gray-50 rounded-lg p-3 text-center">
                <p className="text-xs text-gray-500">Legacy Event Settings</p>
                <p className="text-xl font-bold">{validation.item_counts?.legacy_event_settings ?? 0}</p>
              </div>
              <div className="bg-gray-50 rounded-lg p-3 text-center">
                <p className="text-xs text-gray-500">Hub Event Items</p>
                <p className="text-xl font-bold">{validation.item_counts?.hub_event_items ?? 0}</p>
              </div>
              <div className="bg-gray-50 rounded-lg p-3 text-center">
                <p className="text-xs text-gray-500">Legacy Campaigns</p>
                <p className="text-xl font-bold">{validation.item_counts?.legacy_campaigns ?? 0}</p>
              </div>
              <div className="bg-gray-50 rounded-lg p-3 text-center">
                <p className="text-xs text-gray-500">Hub Campaign Items</p>
                <p className="text-xl font-bold">{validation.item_counts?.hub_campaign_items ?? 0}</p>
              </div>
            </div>
            <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
              {['event_total', 'event_confirmed', 'campaign_total', 'campaign_confirmed'].map((key) => {
                const amt = validation.amounts?.[key];
                const isMatch = amt?.match;
                return (
                  <div key={key} className={`rounded-lg p-3 text-center border ${isMatch ? 'bg-green-50 border-green-200' : 'bg-red-50 border-red-200'}`}>
                    <p className="text-xs text-gray-500 capitalize">{key.replace(/_/g, ' ')}</p>
                    <p className="text-sm font-medium">Legacy: {amt?.legacy ?? 0}</p>
                    <p className="text-sm font-medium">Hub: {amt?.hub ?? 0}</p>
                    <p className="text-xs mt-1">{isMatch ? 'Match' : 'Mismatch'}</p>
                  </div>
                );
              })}
            </div>
          </div>
        ) : (
          <div className="text-center py-8 text-gray-500">No validation data available.</div>
        )}
      </div>

      {/* Dry Run Actions */}
      <div className="bg-white rounded-lg border shadow-sm p-6">
        <h3 className="text-base font-semibold text-gray-900 mb-4">Dry Run Backfill</h3>
        <p className="text-sm text-gray-600 mb-4">
          These buttons run the backfill in <strong>dry-run mode</strong> (no data changes).
          Review the results before running a real backfill via SQL/RPC directly.
        </p>
        <div className="flex flex-wrap gap-3">
          <button
            onClick={() => runDryRun('events')}
            disabled={dryRunLoading}
            className="px-4 py-2 text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 rounded-lg disabled:opacity-50"
          >
            {dryRunLoading && dryRunResult?.type !== 'events' ? <Loader2 className="w-4 h-4 animate-spin inline mr-1" /> : null}
            Dry Run Event Payments
          </button>
          <button
            onClick={() => runDryRun('campaigns')}
            disabled={dryRunLoading}
            className="px-4 py-2 text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 rounded-lg disabled:opacity-50"
          >
            {dryRunLoading && dryRunResult?.type !== 'campaigns' ? <Loader2 className="w-4 h-4 animate-spin inline mr-1" /> : null}
            Dry Run Group Campaigns
          </button>
        </div>
        {dryRunResult && (
          <div className="mt-4 bg-gray-50 rounded-lg p-4">
            <h4 className="text-sm font-semibold text-gray-900 mb-2">
              Dry Run Result: {dryRunResult.type === 'events' ? 'Event Payments' : 'Group Campaigns'}
            </h4>
            <div className="grid grid-cols-2 md:grid-cols-3 gap-3 text-sm">
              <p>Items to create: <strong>{dryRunResult.items_created ?? 0}</strong></p>
              <p>Items to update: <strong>{dryRunResult.items_updated ?? 0}</strong></p>
              <p>Links to create: <strong>{dryRunResult.links_created ?? 0}</strong></p>
              <p>Contributions to create: <strong>{dryRunResult.contributions_created ?? 0}</strong></p>
              <p>Contributions to skip: <strong>{dryRunResult.contributions_skipped ?? 0}</strong></p>
              <p>Errors: <strong>{(dryRunResult.errors || []).length}</strong></p>
            </div>
            {(dryRunResult.errors || []).length > 0 && (
              <div className="mt-2">
                <p className="text-sm font-medium text-red-600">Errors:</p>
                <ul className="text-xs text-red-600 list-disc list-inside mt-1 max-h-32 overflow-y-auto">
                  {dryRunResult.errors.map((err, i) => (
                    <li key={i}>{err}</li>
                  ))}
                </ul>
              </div>
            )}
          </div>
        )}
      </div>

      {/* Compliance Notice */}
      <div className="bg-slate-50 border border-slate-200 rounded-lg p-4 flex items-start gap-3">
        <AlertTriangle className="w-5 h-5 text-slate-600 flex-shrink-0 mt-0.5" />
        <div className="text-sm text-slate-800">
          <p className="font-medium mb-1">Backfill Safety Notice</p>
          <p>
            Real backfill must be run by a database admin using the RPCs with dry_run = false.
            Do not run real backfill without reviewing dry-run results and confirming no duplicate risks.
            Legacy tables will never be modified, deleted, or renamed.
          </p>
        </div>
      </div>
    </div>
  );
}
