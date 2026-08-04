import logger from '../../utils/logger';
import React, { useState, useEffect, useCallback, useRef, useMemo } from 'react';
import { logActivity } from '../../utils/activityLogger';
import ConversationList from './ConversationList';
import ChatWindow from './ChatWindow';
import CreateGroupChat from './CreateGroupChat';
import { ensureDmThreadWith, fetchMyThreads, findMyThreadById, findMyThreadByOtherUserId } from '../../api/dm';
import { getAuthSession, getMyProfileFull } from '../../api/auth';
import { createRealtimeChannel } from '../../api/realtime';
import { useNotification } from '../../hooks/useNotification';
import useConnectionsPanel from '../../hooks/useConnectionsPanel';
import ConnectionsPanel from './ConnectionsPanel';
import { useLocation } from 'react-router-dom';
import { debounce } from '../../utils/debounce';
import { Users } from 'lucide-react';

const MessagingSystem = () => {
  const { showInfo, showSuccess, showError } = useNotification();
  const location = useLocation();
  const [loading, setLoading] = useState(true);
  const [threads, setThreads] = useState([]);
  const [selectedThread, setSelectedThread] = useState(null);
  const [source, setSource] = useState(null);
  const [currentUser, setCurrentUser] = useState(null);
  const [error, setError] = useState(null);
  // Track component mount state
  // eslint-disable-next-line no-unused-vars
  const isMountedRef = useRef(true);
  const errorNotifiedRef = useRef(false);
  const fetchingConvsRef = useRef(false);
  const lastFetchAtRef = useRef(0);
  const convErrNotifiedRef = useRef(false);
  const initRef = useRef(false);
  const [showGroupChat, setShowGroupChat] = useState(false);

  // Always call hooks at the top level (badge for pending received requests)
  const { counts } = useConnectionsPanel(currentUser?.id);

  // Optimistically update thread's can_send after connection acceptance
  const markThreadAsConnected = useCallback((otherUserId) => {
    setThreads(prev =>
      prev.map(t =>
        t.other_user_id === otherUserId
          ? { ...t, can_send: true }
          : t
      )
    );
    // Also update selectedThread if it matches
    setSelectedThread(prev =>
      prev && prev.other_user_id === otherUserId
        ? { ...prev, can_send: true }
        : prev
    );
  }, []);

  // Fetch current user (session + profile)
  useEffect(() => {
    if (initRef.current) return;
    initRef.current = true;
    // Preselect peer stub from query string so right panel isn't empty
    try {
      const params = new URLSearchParams(window.location.search);
      const peerInit = params.get('peer');
      if (peerInit) {
        setSelectedThread({ other_user_id: peerInit });
      }
    } catch (err) { /* P3 fix (FE-007): log instead of swallow */ logger.warn('MessagingSystem: peer param parsing failed', err); }

    const fetchCurrentUser = async () => {
      try {
        const { session } = await getAuthSession();
        const user = session?.user;
        if (user) {
          // Try to fetch profile (non-fatal if fails)
          let profile = null;
          try {
            // P0 CLS fix: fetch self-profile via SECURITY DEFINER RPC
            profile = await getMyProfileFull();
          } catch (perr) {
            logger.warn('MessagingSystem: profile fetch failed', perr);
            profile = null;
          }
          setCurrentUser(profile ? { ...user, ...profile } : user);
        }
      } catch (err) {
        logger.error('Error fetching user:', err);
        setError('Failed to load user profile');
        if (!errorNotifiedRef.current) {
          showError('Failed to load user profile');
          errorNotifiedRef.current = true;
        }
      }
    };
    fetchCurrentUser();
    logActivity({ action: 'messages_page_view', route: '/messages' });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Persist tab via query param
  const getTabFromQS = () => {
    const params = new URLSearchParams(window.location.search);
    const t = (params.get('tab') || 'chats').toLowerCase();
    return t === 'connections' ? 'connections' : 'chats';
  };
  const [activeTab, setActiveTab] = useState(getTabFromQS());
  const setTab = useCallback((tab) => {
    const t = tab === 'connections' ? 'connections' : 'chats';
    const params = new URLSearchParams(window.location.search);
    params.set('tab', t);
    const newUrl = `${window.location.pathname}?${params.toString()}`;
    window.history.replaceState({}, '', newUrl);
    setActiveTab(t);
  }, []);

  useEffect(() => {
    setActiveTab(getTabFromQS());
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [window.location.search]);

  // Fetch all DM threads via view v_my_dm_threads
  const fetchUserThreads = useCallback(async () => {
    if (!currentUser) return;
    const now = Date.now();
    if (fetchingConvsRef.current || (now - lastFetchAtRef.current) < 500) {
      return;
    }
    fetchingConvsRef.current = true;
    // P0 fix: network timeout — prevent indefinite spinner
    const fetchController = new AbortController();
    const fetchTimeout = setTimeout(() => fetchController.abort(), 15000);
    try {
      const hasThreads = Array.isArray(threads) && threads.length > 0;
      if (!hasThreads) setLoading(true);
      const data = await fetchMyThreads({ abortSignal: fetchController.signal });
      setThreads(Array.isArray(data) ? data : []);
      setError(null);
      logActivity({ action: 'dm_threads_list_load', meta: { count: (data || []).length }, route: '/messages' });
    } catch (err) {
      if (err.name === 'AbortError') {
        logger.error('Thread fetch timed out after 15s');
        setError('Loading conversations timed out. Please refresh the page.');
      } else {
        logger.error('Error fetching threads:', err);
        setError('Failed to load conversations');
      }
      if (!convErrNotifiedRef.current) {
        showError(err.name === 'AbortError' ? 'Loading timed out. Please refresh.' : 'Failed to load conversations');
        convErrNotifiedRef.current = true;
        setTimeout(() => { convErrNotifiedRef.current = false; }, 5000);
      }
    } finally {
      clearTimeout(fetchTimeout);
      setLoading(false);
      fetchingConvsRef.current = false;
      lastFetchAtRef.current = Date.now();
    }
  }, [currentUser, showError, threads]);

  useEffect(() => {
    if (currentUser) {
      fetchUserThreads();
    }
  }, [currentUser, fetchUserThreads]);

  // Debounced refresh
  const debouncedRefresh = useMemo(() => debounce(fetchUserThreads, 350), [fetchUserThreads]);

  // Current thread ids for filtering events
  const threadIds = useMemo(() => (Array.isArray(threads) ? threads.map(t => t.thread_id).filter(Boolean) : []), [threads]);
  const threadIdsKey = useMemo(() => threadIds.join(','), [threadIds]);

  // Global realtime subscriptions with channel registry and batching
  useEffect(() => {
    if (!currentUser?.id) return undefined;

    const createdChannels = [];
    const effectId = `${Date.now()}-${Math.random().toString(36).slice(2)}`;
    const batchSize = 20;

    for (let i = 0; i < threadIds.length; i += batchSize) {
      const batch = threadIds.slice(i, i + batchSize);
      if (batch.length === 0) continue;
      const topic = `dm-inbox:${currentUser.id}:${i / batchSize}:${effectId}`;
      const ch = createRealtimeChannel(topic);
      createdChannels.push(ch);
      const inFilter = `in.(${batch.join(',')})`;

      ch.on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'dm_messages', filter: `thread_id=${inFilter}` }, () => debouncedRefresh());
      ch.on('postgres_changes', { event: 'UPDATE', schema: 'public', table: 'dm_messages', filter: `thread_id=${inFilter}` }, () => debouncedRefresh());
      ch.on('postgres_changes', { event: 'UPDATE', schema: 'public', table: 'dm_threads', filter: `id=${inFilter}` }, () => debouncedRefresh());
      ch.subscribe();
    }

    const partTopic = `dm-participation:${currentUser.id}:${effectId}`;
    const chPart = createRealtimeChannel(partTopic);
    createdChannels.push(chPart);
    chPart.on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'dm_participants', filter: `user_id=eq.${currentUser.id}` }, () => debouncedRefresh());
    chPart.subscribe();

    return () => {
      for (const ch of createdChannels) {
        try { ch.unsubscribe(); } catch (e) { void e; }
      }
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [currentUser?.id, threadIdsKey, debouncedRefresh]);

  // Refresh on window focus
  useEffect(() => {
    const onFocus = () => { fetchUserThreads(); };
    window.addEventListener('focus', onFocus);
    return () => window.removeEventListener('focus', onFocus);
  }, [fetchUserThreads]);

  // If /messages?peer=<id> present, try to select that thread or create it
  const processedParamsRef = useRef({ thread: null, peer: null });
  useEffect(() => {
    (async () => {
      try {
        const params = new URLSearchParams(location.search || window.location.search);
        // P3 note (FE-009): Legacy URL param names (threadId, conversationId, thread)
        // are supported for backward compatibility. These should be consolidated to a
        // single canonical param name (e.g., 'threadId') in a future route cleanup.
        const threadIdParam = params.get('threadId');
        const conversationIdParam = params.get('conversationId');
        const thread = threadIdParam || conversationIdParam || params.get('thread');
        const peer = params.get('peer');
        const src = params.get('source');
        setSource(src || null);
        if (!currentUser) return;

        // Avoid reprocessing same values (StrictMode / HMR)
        if (processedParamsRef.current.thread === thread && processedParamsRef.current.peer === peer) {
          return;
        }

        processedParamsRef.current = { thread, peer };

        if (thread) {
          const found = await findMyThreadById(thread);
          if (found) {
            setSelectedThread(found);
            try {
              const params2 = new URLSearchParams(window.location.search);
              params2.set('thread', found.thread_id);
              params2.delete('threadId');
              params2.delete('conversationId');
              params2.delete('peer');
              const newUrl = `${window.location.pathname}?${params2.toString()}`;
              window.history.replaceState({}, '', newUrl);
            } catch (err) { /* P3 fix (FE-007): log instead of swallow */ logger.warn('MessagingSystem: URL update failed', err); }
            return;
          }
        }

        if (peer) {
          const existing = await findMyThreadByOtherUserId(peer);
          if (existing) {
            setSelectedThread(existing);
            try {
              const params2 = new URLSearchParams(window.location.search);
              params2.set('thread', existing.thread_id);
              params2.delete('threadId');
              params2.delete('conversationId');
              params2.delete('peer');
              const newUrl = `${window.location.pathname}?${params2.toString()}`;
              window.history.replaceState({}, '', newUrl);
            } catch (err) { /* P3 fix (FE-007): log instead of swallow */ logger.warn('MessagingSystem: URL update failed', err); }
            return;
          }
          await handleCreateConversation(peer);
          setSelectedThread((cur) => cur || { other_user_id: peer });
        }
      } catch (err) { /* P3 fix (FE-007): log instead of swallow */ logger.warn('MessagingSystem: thread/peer param processing failed', err); }
    })();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [location.search, currentUser]);

  const handleSelectThread = (thread) => {
    try {
      const params = new URLSearchParams(window.location.search);
      if (thread?.thread_id) {
        // 1) Push URL to thread
        params.set('thread', thread.thread_id);
        params.delete('peer');
        processedParamsRef.current = { thread: thread.thread_id, peer: null };
        const newUrl = `${window.location.pathname}?${params.toString()}`;
        window.history.replaceState({}, '', newUrl);
        // 2) Resolve from current threads list to avoid stale object
        const resolved = (Array.isArray(threads) ? threads : []).find(t => String(t.thread_id) === String(thread.thread_id));
        setSelectedThread(resolved || thread);
      } else if (thread?.other_user_id) {
        // No thread yet — set peer in URL and kick off creation flow
        params.set('peer', thread.other_user_id);
        params.delete('thread');
        processedParamsRef.current = { thread: null, peer: thread.other_user_id };
        const newUrl = `${window.location.pathname}?${params.toString()}`;
        window.history.replaceState({}, '', newUrl);
        setSelectedThread({ other_user_id: thread.other_user_id });
        // Fire and forget ensure; selection will normalize to thread via URL effect
        handleCreateConversation(thread.other_user_id);
      } else {
        setSelectedThread(thread || null);
      }
    } catch (_) {
      setSelectedThread(thread || null);
    }
    logActivity({ action: 'dm_open_thread', meta: { threadId: thread?.thread_id }, route: '/messages' });
  };

  const handleCreateConversation = async (targetUserId) => {

    try {
      showInfo('Creating conversation...');
      setLoading(true);
      let ensuredId = null;
      try {
        ensuredId = await ensureDmThreadWith(targetUserId);
      } catch (e) {
        logger.warn('ensureDmThreadWith failed:', e?.message || e);
      }

      await fetchUserThreads();
      if (ensuredId) {
        const found = await findMyThreadById(ensuredId);
        if (found) {
          setSelectedThread(found);
          showSuccess('Conversation ready.');
          return;
        }
      }
      const thread = (Array.isArray(threads) ? threads : []).find(t => String(t.other_user_id) === String(targetUserId));
      if (thread) {
        setSelectedThread(thread);
        showSuccess('Conversation ready.');
      } else {
        const data = await findMyThreadByOtherUserId(targetUserId);
        if (data) {
          setSelectedThread(data);
          showSuccess('Conversation ready.');
        } else {
          showInfo("You're not connected yet. The conversation will appear after your connection is approved.");
        }
      }
    } catch (err) {
      logger.error('Error starting conversation:', err);
      showError('Unable to start conversation.');
    } finally {
      setLoading(false);
    }
  };

  const handleGroupChatCreated = async ({ conversationId, name }) => {
    // Refresh threads so the new group conversation appears in the list
    await fetchUserThreads();
    setSelectedThread({ thread_id: conversationId, is_group: true, group_name: name, other_user_name: name });
    setShowGroupChat(false);
    logActivity({ action: 'group_chat_created', meta: { conversationId, name }, route: '/messages' });
  };

  if (error) {
    return (
      <div className="flex items-center justify-center h-full">
        <div className="text-center p-6 bg-white rounded-lg shadow-md">
          <h3 className="text-lg font-medium text-gray-900">Error</h3>
          <p className="mt-2 text-gray-600">{error}</p>
          <button className="mt-4 btn-ocean" onClick={() => window.location.reload()}>
            Retry
          </button>
        </div>
      </div>
    );
  }

  return (
    <div data-testid="messages-page" className="flex flex-col" style={{ height: 'calc(100vh - 140px)' }}>
      <div className="max-w-6xl w-full mx-auto bg-white border border-gray-200 rounded-xl shadow-sm overflow-hidden flex flex-col h-full">
        {/* Page Header */}
        <div className="p-4 border-b border-gray-200">
          <div className="flex items-center justify-between">
            <div>
              <h2 className="text-xl font-semibold text-gray-800 flex items-center gap-2">
                Messages
                {counts?.received > 0 && (
                  <span className="inline-flex items-center justify-center text-xs font-medium rounded-full px-2 py-0.5 bg-red-100 text-red-700">
                    {counts.received}
                  </span>
                )}
              </h2>
              {activeTab === 'chats' && (
                <>
                  <p className="mt-1 text-xs text-gray-500">
                    Green dot indicates you are connected and can send messages.
                  </p>
                  {source === 'mentorship' && (
                    <p className="mt-1 text-xs text-blue-600">
                      This conversation is linked to a mentorship. Please keep your messages professional.
                    </p>
                  )}
                </>
              )}
            </div>
            <div className="flex flex-wrap items-center gap-2" role="tablist" aria-label="Message categories">
              <button
                className={`px-3 py-1 rounded-full border ${activeTab==='chats' ? 'bg-ocean-50 border-ocean-300 text-ocean-700' : 'bg-white border-gray-300 text-gray-700'}`}
                onClick={() => setTab('chats')}
                role="tab"
                aria-selected={activeTab === 'chats'}
                aria-controls="chats-panel"
                id="chats-tab"
              >
                Chats
              </button>
              <button
                className={`px-3 py-1 rounded-full border ${activeTab==='connections' ? 'bg-ocean-50 border-ocean-300 text-ocean-700' : 'bg-white border-gray-300 text-gray-700'}`}
                onClick={() => setTab('connections')}
                role="tab"
                aria-selected={activeTab === 'connections'}
                aria-controls="connections-panel"
                id="connections-tab"
              >
                Connections {counts?.received > 0 ? `(${counts.received})` : ''}
              </button>
              {activeTab === 'chats' && (
                <button
                  onClick={() => setShowGroupChat(true)}
                  className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full border bg-white border-ocean-300 text-ocean-700 hover:bg-ocean-50 transition-colors"
                  title="Create a group conversation"
                >
                  <Users className="w-4 h-4" />
                  New Group Chat
                </button>
              )}
            </div>
          </div>
        </div>

        {/* Create Group Chat Modal */}
        <CreateGroupChat
          open={showGroupChat}
          onClose={() => setShowGroupChat(false)}
          onCreated={handleGroupChatCreated}
          currentUser={currentUser}
        />

        {/* Content */}
        {activeTab === 'connections' ? (
          <div className="flex flex-col flex-1 min-h-0 overflow-y-auto" role="tabpanel" id="connections-panel" aria-labelledby="connections-tab">
            <div className="w-full">
              <ConnectionsPanel currentUserId={currentUser?.id} />
            </div>
          </div>
        ) : (
          <div className="flex flex-col md:flex-row flex-1 min-h-0" role="tabpanel" id="chats-panel" aria-labelledby="chats-tab">
            {/* Sidebar */}
            <div className={`${selectedThread ? 'hidden' : 'block'} md:block w-full md:w-96 lg:w-[26rem] border-r border-gray-200 overflow-y-auto`}>
              <ConversationList
                threads={threads}
                loading={loading}
                onSelectThread={handleSelectThread}
                selectedThread={selectedThread}
                currentUser={currentUser}
              />
            </div>

            {/* Main Chat Area */}
            <div className={`flex-1 flex flex-col min-h-0 ${selectedThread ? 'flex' : 'hidden'} md:flex`}>
              <ChatWindow
                key={selectedThread?.thread_id || selectedThread?.other_user_id || 'none'}
                thread={selectedThread}
                currentUser={currentUser}
                onMessageSent={debouncedRefresh}
                onConnectionAccepted={markThreadAsConnected}
                onBack={() => setSelectedThread(null)}
              />
            </div>
          </div>
        )}
      </div>
    </div>
  );
};

export default MessagingSystem;
