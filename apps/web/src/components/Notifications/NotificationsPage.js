import React, { useState, useEffect, useRef, useCallback } from 'react';
import { supabase } from '../../utils/supabase';
import { format } from 'date-fns';
import toast from 'react-hot-toast';
import { Link } from 'react-router-dom';
import {
  BellIcon,
  EnvelopeOpenIcon,
  BriefcaseIcon,
  UserGroupIcon,
  DocumentTextIcon,
  MegaphoneIcon,
  CheckCircleIcon,
} from '@heroicons/react/24/outline';
import Avatar from '../common/Avatar';
import { useAvatars } from '../../hooks/useAvatar';
import logger from '../../utils/logger';
import { useAuth } from '../../contexts/AuthContext';
import DigestCard from './DigestCard';
import { EmptyState } from '../shared/ListStates';
import { ConfirmationDialog } from '../shared';
import {
  getNotificationLink,
  fetchNotifications as fetchNotificationsAPI,
  markOneRead as markOneReadAPI,
  markAllRead as markAllReadAPI,
  subscribeMyNotifications
} from '../../api/notifications.ts';

const TABS = [
  { key: 'all', label: 'All' },
  { key: 'unread', label: 'Unread' },
  { key: 'read', label: 'Read' },
];

const PLACEMENT_NOTIFICATION_TYPES = [
  'application_status',
  'offer_letter_received',
  'offer_withdrawn',
  'placement_bulk_message',
  'interview_scheduled',
  'interview_feedback',
];

const TYPE_ICONS = {
  job: BriefcaseIcon,
  application_status: DocumentTextIcon,
  offer_letter_received: CheckCircleIcon,
  offer_withdrawn: EnvelopeOpenIcon,
  interview_scheduled: UserGroupIcon,
  interview_feedback: DocumentTextIcon,
  placement_bulk_message: MegaphoneIcon,
  default: BellIcon,
};

const NotificationsPage = () => {
  const { user: authUser, profile, getUserRole } = useAuth();
  const currentUser = profile || authUser;
  const isPlacementOfficer = getUserRole() === 'placement_officer';

  const [notifications, setNotifications] = useState([]);
  const [loading, setLoading] = useState(true);
  const [activeTab, setActiveTab] = useState(isPlacementOfficer ? 'placement' : 'all');
  const [incomingRequests, setIncomingRequests] = useState([]);
  const [outgoingRequests, setOutgoingRequests] = useState([]);
  const [requestsLoading, setRequestsLoading] = useState(true);
  const [digest, setDigest] = useState(null);
  // eslint-disable-next-line no-unused-vars
  const [digestLoading, setDigestLoading] = useState(false);
  const [digestPreference, setDigestPreference] = useState('never');
  const [confirmCancelRequest, setConfirmCancelRequest] = useState(null);
  const isMountedRef = useRef(true);
  const notifSubRef = useRef(null);
  const connSubRef = useRef(null);

  const requestUserIds = [
    ...incomingRequests.map(req => req.requester?.id).filter(Boolean),
    ...outgoingRequests.map(req => req.recipient?.id).filter(Boolean)
  ];
  const { avatarUrls } = useAvatars(requestUserIds, {
    useSignedUrls: true,
    autoFetch: requestUserIds.length > 0,
  });

  const fetchNotifications = useCallback(async () => {
    if (!currentUser || !isMountedRef.current) return;
    setLoading(true);
    try {
      const data = await fetchNotificationsAPI({
        limit: 50,
        offset: 0,
        unreadOnly: activeTab === 'unread',
        readOnly: activeTab === 'read',
      });
      if (isMountedRef.current) setNotifications(data || []);
    } catch (err) {
      logger.error('Error fetching notifications:', err);
      toast.error('Failed to load notifications');
    } finally {
      if (isMountedRef.current) setLoading(false);
    }
  }, [currentUser, activeTab]);

  const fetchConnectionRequests = useCallback(async () => {
    if (!currentUser || !isMountedRef.current) return;
    if (isPlacementOfficer) {
      setIncomingRequests([]);
      setOutgoingRequests([]);
      setRequestsLoading(false);
      return;
    }
    setRequestsLoading(true);
    try {
      const { data: incoming, error: incomingError } = await supabase
        .from('connections')
        .select(`id, status, created_at, requester:profiles!requester_id(id, full_name, avatar_url, job_title, company)`)
        .eq('recipient_id', currentUser.id)
        .eq('status', 'pending');
      if (incomingError) throw incomingError;
      if (isMountedRef.current) setIncomingRequests(incoming || []);

      const { data: outgoing, error: outgoingError } = await supabase
        .from('connections')
        .select(`id, status, created_at, recipient:profiles!recipient_id(id, full_name, avatar_url, job_title, company)`)
        .eq('requester_id', currentUser.id)
        .eq('status', 'pending');
      if (outgoingError) throw outgoingError;
      if (isMountedRef.current) setOutgoingRequests(outgoing || []);
    } catch (error) {
      logger.error('Error fetching connection requests:', error);
      toast.error('Failed to load connection requests.');
    } finally {
      if (isMountedRef.current) setRequestsLoading(false);
    }
  }, [currentUser, isPlacementOfficer]);

  const handleNotificationsUpdate = useCallback(() => {
    if (!isMountedRef.current) return;
    fetchNotifications();
  }, [fetchNotifications]);

  const handleConnectionsUpdate = useCallback(() => {
    if (!isMountedRef.current) return;
    fetchConnectionRequests();
  }, [fetchConnectionRequests]);

  const fetchDigest = useCallback(async () => {
    if (!currentUser?.id || !isMountedRef.current) return;
    const { data: profileData } = await supabase
      .from('profiles')
      .select('digest_preference')
      .eq('id', currentUser.id)
      .single();
    const preference = profileData?.digest_preference || 'never';
    setDigestPreference(preference);
    if (preference !== 'daily') return;
    // Smart digest edge function not yet implemented — skip gracefully.
    // Re-enable when smart-digest-summary edge function is built.
    setDigest(null);
  }, [currentUser?.id]);

  const fetchNotificationsRef = useRef(fetchNotifications);
  const fetchConnectionRequestsRef = useRef(fetchConnectionRequests);
  const handleNotificationsUpdateRef = useRef(handleNotificationsUpdate);
  const handleConnectionsUpdateRef = useRef(handleConnectionsUpdate);

  useEffect(() => { fetchNotificationsRef.current = fetchNotifications; }, [fetchNotifications]);
  useEffect(() => { fetchConnectionRequestsRef.current = fetchConnectionRequests; }, [fetchConnectionRequests]);
  useEffect(() => { handleNotificationsUpdateRef.current = handleNotificationsUpdate; }, [handleNotificationsUpdate]);
  useEffect(() => { handleConnectionsUpdateRef.current = handleConnectionsUpdate; }, [handleConnectionsUpdate]);

  useEffect(() => {
    if (!currentUser?.id) return;
    isMountedRef.current = true;
    fetchNotifications();
    fetchConnectionRequests();
    fetchDigest();
    return () => { isMountedRef.current = false; };
  }, [currentUser?.id, activeTab, fetchNotifications, fetchConnectionRequests, fetchDigest]);

  useEffect(() => {
    if (!currentUser?.id) return;
    try {
      notifSubRef.current = subscribeMyNotifications(currentUser.id, () => {
        handleNotificationsUpdateRef.current();
      });
    } catch (err) {
      logger.warn('Notifications realtime subscription failed:', err);
      notifSubRef.current = null;
    }
    if (!isPlacementOfficer) {
      connSubRef.current = supabase
        .channel(`connections:${currentUser.id}:${Date.now()}`)
        .on(
          'postgres_changes',
          { event: '*', schema: 'public', table: 'connections' },
          () => handleConnectionsUpdateRef.current()
        )
        .subscribe();
    }
    return () => {
      if (notifSubRef.current) supabase.removeChannel(notifSubRef.current).catch(() => {});
      if (connSubRef.current) supabase.removeChannel(connSubRef.current).catch(() => {});
    };
  }, [currentUser?.id, isPlacementOfficer]);

  const markAsRead = async (notificationId) => {
    try {
      await markOneReadAPI(notificationId);
      setNotifications(prev => prev.map(n => n.id === notificationId ? { ...n, is_read: true } : n));
    } catch (err) {
      logger.error('Error marking notification as read:', err);
      toast.error('Failed to mark notification as read');
    }
  };

  const markAllAsRead = async () => {
    if (!currentUser || notifications.length === 0) return;
    try {
      await markAllReadAPI();
      setNotifications(prev => prev.map(n => ({ ...n, is_read: true })));
      toast.success('All notifications marked as read');
      fetchNotifications();
    } catch (err) {
      logger.error('Error marking all notifications as read:', err);
      toast.error('Failed to mark notifications as read');
    }
  };

  const handleConnectionResponse = async (requestId, newStatus) => {
    try {
      // Defense-in-depth: verify current user is the recipient before updating
      const { data: conn } = await supabase
        .from('connections')
        .select('id')
        .eq('id', requestId)
        .eq('recipient_id', currentUser.id)
        .maybeSingle();
      if (!conn) {
        toast.error('You are not authorized to update this request.');
        return;
      }
      const { error } = await supabase.from('connections').update({ status: newStatus }).eq('id', requestId);
      if (error) throw error;
      toast.success(`Request ${newStatus === 'accepted' ? 'accepted' : 'declined'}.`);
      fetchConnectionRequests();
    } catch (error) {
      logger.error('Error responding to request:', error);
      toast.error('Failed to update connection.');
    }
  };

  const handleCancelRequest = (requestId) => setConfirmCancelRequest(requestId);

  const confirmCancelRequestAction = async () => {
    if (!confirmCancelRequest) return;
    try {
      // Defense-in-depth: verify current user is the requester before deleting
      const { data: conn } = await supabase
        .from('connections')
        .select('id')
        .eq('id', confirmCancelRequest)
        .eq('requester_id', currentUser.id)
        .maybeSingle();
      if (!conn) {
        toast.error('You are not authorized to cancel this request.');
        return;
      }
      const { error } = await supabase.from('connections').delete().eq('id', confirmCancelRequest);
      if (error) throw error;
      toast.success('Request cancelled.');
      fetchConnectionRequests();
    } catch (error) {
      logger.error('Error cancelling request:', error);
      toast.error('Failed to cancel request.');
    } finally {
      setConfirmCancelRequest(null);
    }
  };

  const formatDate = (dateString) => {
    try { return format(new Date(dateString), 'MMM dd, yyyy'); }
    catch (err) { return 'Unknown date'; }
  };

  const handleTabChange = (tab) => setActiveTab(tab);

  const displayNotifications = activeTab === 'placement'
    ? notifications.filter(n => PLACEMENT_NOTIFICATION_TYPES.includes(n.type))
    : notifications;

  const unreadCount = notifications.filter(n => !n.is_read).length;
  const placementCount = notifications.filter(n => PLACEMENT_NOTIFICATION_TYPES.includes(n.type)).length;

  const renderConnectionRequests = () => (
    <div className="mb-8">
      <h2 className="text-xl font-bold fc-heading mb-4">Connection Requests</h2>
      {requestsLoading ? (
        <div className="fc-card p-6 text-center">
          <div className="animate-spin rounded-full h-8 w-8 border-t-2 border-b-2 border-[var(--fc-primary)] mx-auto"></div>
        </div>
      ) : (
        <div className="space-y-5">
          {incomingRequests.length > 0 && (
            <div className="fc-card p-5">
              <h3 className="text-base font-bold fc-heading mb-3">Incoming Requests</h3>
              <div className="space-y-4">
                {incomingRequests.map(req => (
                  <div key={req.id} className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 py-3 border-b border-[var(--fc-divider)] last:border-0 last:pb-0 first:pt-0">
                    <div className="flex items-center gap-3">
                      <Avatar src={avatarUrls[req.requester.id] || req.requester.avatar_url || null} alt={req.requester.full_name} size={44} />
                      <div>
                        <Link to={`/profile/${req.requester.id}`} className="text-sm font-semibold text-[var(--fc-text-heading)] hover:text-[var(--fc-primary)]">
                          {req.requester.full_name}
                        </Link>
                        <p className="text-xs fc-muted">
                          {req.requester.job_title} {req.requester.company ? `at ${req.requester.company}` : ''}
                        </p>
                        <p className="text-xs text-[var(--fc-text-light)]">Requested {formatDate(req.created_at)}</p>
                      </div>
                    </div>
                    <div className="flex gap-2">
                      <button onClick={() => handleConnectionResponse(req.id, 'accepted')} className="fc-btn-primary px-4 py-2 text-xs min-h-[36px]">Accept</button>
                      <button onClick={() => handleConnectionResponse(req.id, 'declined')} className="fc-btn-secondary px-4 py-2 text-xs min-h-[36px] text-red-600 border-red-200 hover:bg-red-50 hover:border-red-300">Decline</button>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          )}

          {outgoingRequests.length > 0 && (
            <div className="fc-card p-5">
              <h3 className="text-base font-bold fc-heading mb-3">Sent Requests</h3>
              <div className="space-y-4">
                {outgoingRequests.map(req => (
                  <div key={req.id} className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 py-3 border-b border-[var(--fc-divider)] last:border-0 last:pb-0 first:pt-0">
                    <div className="flex items-center gap-3">
                      <Avatar src={avatarUrls[req.recipient.id] || req.recipient.avatar_url || null} alt={req.recipient.full_name} size={44} />
                      <div>
                        <Link to={`/profile/${req.recipient.id}`} className="text-sm font-semibold text-[var(--fc-text-heading)] hover:text-[var(--fc-primary)]">
                          {req.recipient.full_name}
                        </Link>
                        <p className="text-xs fc-muted">
                          {req.recipient.job_title} {req.recipient.company ? `at ${req.recipient.company}` : ''}
                        </p>
                        <p className="text-xs text-[var(--fc-text-light)]">Sent {formatDate(req.created_at)}</p>
                      </div>
                    </div>
                    <button onClick={() => handleCancelRequest(req.id)} className="fc-btn-secondary px-4 py-2 text-xs min-h-[36px]">Cancel</button>
                  </div>
                ))}
              </div>
            </div>
          )}

          {incomingRequests.length === 0 && outgoingRequests.length === 0 && (
            <div className="fc-card p-6 text-center">
              <p className="fc-body">No pending connection requests</p>
            </div>
          )}
        </div>
      )}
    </div>
  );

  return (
    <main className="max-w-7xl mx-auto px-4 py-6" role="main">
      <header className="mb-6">
        <p className="text-sm fc-muted mb-2">Updates</p>
        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
          <div>
            <h1 className="text-3xl sm:text-4xl font-bold fc-heading tracking-tight">Notifications</h1>
            <p className="text-base fc-body mt-1">
              Stay on top of drive activity, applications, and account updates.
            </p>
          </div>
          <button
            onClick={markAllAsRead}
            disabled={notifications.length === 0 || loading}
            className="fc-btn-secondary inline-flex items-center justify-center gap-2 px-5 py-2.5 text-sm min-h-[44px] disabled:opacity-50 disabled:cursor-not-allowed"
          >
            <EnvelopeOpenIcon className="w-4 h-4" />
            Mark all as read
          </button>
        </div>
      </header>

      {/* Stat cards */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 mb-6">
        <div className="fc-card p-5 flex items-start gap-4">
          <div className="w-11 h-11 rounded-xl flex items-center justify-center flex-shrink-0" style={{ background: 'rgba(65, 101, 225, 0.12)' }}>
            <BellIcon className="w-6 h-6 text-[var(--fc-primary-text)]" />
          </div>
          <div>
            <p className="text-sm fc-muted">Total</p>
            <p className="text-2xl font-bold fc-heading">{notifications.length}</p>
          </div>
        </div>
        <div className="fc-card p-5 flex items-start gap-4">
          <div className="w-11 h-11 rounded-xl flex items-center justify-center flex-shrink-0" style={{ background: 'rgba(245, 158, 11, 0.12)' }}>
            <EnvelopeOpenIcon className="w-6 h-6" style={{ color: '#B45309' }} />
          </div>
          <div>
            <p className="text-sm fc-muted">Unread</p>
            <p className="text-2xl font-bold fc-heading">{unreadCount}</p>
          </div>
        </div>
        {isPlacementOfficer && (
          <div className="fc-card p-5 flex items-start gap-4">
            <div className="w-11 h-11 rounded-xl flex items-center justify-center flex-shrink-0" style={{ background: 'rgba(85, 181, 166, 0.12)' }}>
              <BriefcaseIcon className="w-6 h-6" style={{ color: '#3D8B7E' }} />
            </div>
            <div>
              <p className="text-sm fc-muted">Placement</p>
              <p className="text-2xl font-bold fc-heading">{placementCount}</p>
            </div>
          </div>
        )}
      </div>

      {/* Connection Requests Section - hidden for Placement Officers */}
      {!isPlacementOfficer && renderConnectionRequests()}

      {/* Smart Digest Section - Only for daily digest users */}
      {digest && digestPreference === 'daily' && activeTab === 'all' && (
        <div className="mb-6">
          <DigestCard digest={digest} onDismiss={() => setDigest(null)} />
        </div>
      )}

      {/* Notifications Section */}
      <div className="fc-card overflow-hidden">
        <div className="flex items-center justify-between px-5 py-4 border-b border-[var(--fc-divider)]">
          <h2 className="text-lg font-bold fc-heading">All Notifications</h2>
          {unreadCount > 0 && (
            <span className="fc-pill fc-pill-blue">{unreadCount} unread</span>
          )}
        </div>

        {/* Tabs */}
        <div className="flex border-b border-[var(--fc-divider)]" role="tablist" aria-label="Notification filters">
          {TABS.map(tab => (
            <button
              key={tab.key}
              role="tab"
              aria-selected={activeTab === tab.key}
              aria-controls={`notifications-tabpanel-${tab.key}`}
              onClick={() => handleTabChange(tab.key)}
              className={`flex-1 py-3 px-4 text-sm font-medium text-center transition-colors focus:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-[var(--fc-primary)] ${
                activeTab === tab.key
                  ? 'bg-[var(--fc-surface-soft)] border-b-2 border-[var(--fc-primary)] text-[var(--fc-primary-text)]'
                  : 'text-[var(--fc-text-muted)] hover:bg-[var(--fc-surface-soft)]'
              }`}
            >
              {tab.label}
            </button>
          ))}
          {isPlacementOfficer && (
            <button
              key="placement"
              role="tab"
              aria-selected={activeTab === 'placement'}
              aria-controls="notifications-tabpanel-placement"
              onClick={() => handleTabChange('placement')}
              className={`flex-1 py-3 px-4 text-sm font-medium text-center transition-colors focus:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-[var(--fc-primary)] ${
                activeTab === 'placement'
                  ? 'bg-[var(--fc-surface-soft)] border-b-2 border-[var(--fc-primary)] text-[var(--fc-primary-text)]'
                  : 'text-[var(--fc-text-muted)] hover:bg-[var(--fc-surface-soft)]'
              }`}
            >
              Placement
            </button>
          )}
        </div>

        {/* Notification List */}
        <div id={`notifications-tabpanel-${activeTab}`} role="tabpanel" aria-labelledby={`tab-${activeTab}`}>
          {loading ? (
            <div className="text-center py-10">
              <div className="animate-spin rounded-full h-8 w-8 border-t-2 border-b-2 border-[var(--fc-primary)] mx-auto"></div>
              <p className="mt-3 text-sm fc-muted">Loading notifications...</p>
            </div>
          ) : displayNotifications.length > 0 ? (
            <div className="divide-y divide-[var(--fc-divider)]">
              {displayNotifications.map(notification => {
                const safeLink = getNotificationLink(notification);
                const Icon = TYPE_ICONS[notification.type] || TYPE_ICONS.default;
                return (
                  <Link
                    key={notification.id}
                    to={safeLink}
                    className="block focus:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-[var(--fc-primary)]"
                    onClick={() => !notification.is_read && markAsRead(notification.id)}
                  >
                    <div className={`p-4 hover:bg-[var(--fc-surface-soft)] transition-colors ${!notification.is_read ? 'bg-[var(--fc-primary-soft)]' : ''}`}>
                      <div className="flex items-start gap-4">
                        <div className="w-10 h-10 rounded-xl flex items-center justify-center flex-shrink-0" style={{ background: !notification.is_read ? 'rgba(65, 101, 225, 0.12)' : 'var(--fc-gray-pill)' }}>
                          <Icon className={`w-5 h-5 ${!notification.is_read ? 'text-[var(--fc-primary-text)]' : 'text-[var(--fc-text-muted)]'}`} />
                        </div>
                        <div className="flex-1 min-w-0">
                          <div className="flex items-start justify-between gap-3">
                            <h3 className={`text-sm font-semibold truncate ${!notification.is_read ? 'text-[var(--fc-text-heading)]' : 'text-[var(--fc-text-body)]'}`}>
                              {notification.title}
                            </h3>
                            <span className="text-xs text-[var(--fc-text-light)] flex-shrink-0">{formatDate(notification.created_at)}</span>
                          </div>
                          <p className="text-sm fc-body mt-0.5 line-clamp-2">{notification.message}</p>
                        </div>
                        {!notification.is_read && (
                          <span className="w-2 h-2 rounded-full bg-[var(--fc-primary)] flex-shrink-0 mt-2" aria-hidden="true" />
                        )}
                      </div>
                    </div>
                  </Link>
                );
              })}
            </div>
          ) : (
            <div className="p-8">
              <EmptyState
                iconType="default"
                title={activeTab === 'placement' ? 'No placement notifications' : 'No notifications'}
                description={activeTab === 'placement' ? 'Placement-related updates will appear here.' : "You're all caught up! New notifications will appear here."}
              />
            </div>
          )}
        </div>
      </div>

      <ConfirmationDialog
        isOpen={!!confirmCancelRequest}
        onClose={() => setConfirmCancelRequest(null)}
        onConfirm={confirmCancelRequestAction}
        title="Cancel Connection Request"
        description="Are you sure you want to cancel this connection request? This action cannot be undone."
        confirmText="Cancel Request"
        variant="danger"
      />
    </main>
  );
};

export default NotificationsPage;
