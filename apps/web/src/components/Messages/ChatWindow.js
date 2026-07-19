import logger from '../../utils/logger';
import React, { useState, useEffect, useRef, useMemo, useCallback } from 'react';
import PropTypes from 'prop-types';
import { supabase, createThread, checkConnectionStatus } from '../../utils/supabase';
import { useLocation, useNavigate } from 'react-router-dom';
import { idempotentConnect, getLatestEdge, acceptPending, declinePending, cancelPending } from '../../utils/connections';
import {
  PaperAirplaneIcon,
  ChatBubbleLeftRightIcon,
  ExclamationTriangleIcon,
  UserPlusIcon,
  ArrowLeftIcon,
  PaperClipIcon,
  MagnifyingGlassIcon,
  XMarkIcon,
} from '@heroicons/react/24/outline';
import toast from 'react-hot-toast';
import MessageBubble from './MessageBubble';
import { format } from 'date-fns';
import { getDisconnectCooldown, clearDisconnectCooldown, formatCooldownTime } from '../../utils/ui';
import AvatarComponent from '../common/Avatar';
import { useDmRealtime } from '../../hooks/useDmRealtime';
import { useAvatar } from '../../hooks/useAvatar';
import { ensureDmThreadWith, sendDmMessage, mapDmErrorToMessage, fetchThreadMessages } from '../../api/dm';
import { useProfileById } from '../../hooks/useProfileById';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import ToneAssistant from '../common/ToneAssistant';
import { buildCompanyPath, buildJobPath, buildProfilePath } from '../../utils/canonicalRoutes';
import { buildMessageAttachmentPath } from '../../utils/storagePath';

const MAX_FILE_SIZE = 10 * 1024 * 1024; // 10MB (aligned with MessageBubble.js)
const ALLOWED_FILE_TYPES = [
  'image/jpeg', 'image/png', 'image/gif', 'image/webp',
  'application/pdf', 'application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'text/plain', 'application/vnd.ms-excel', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
];

// P0 fix (FE-002): Extension blocklist — block executable/script types even if MIME is spoofed
const BLOCKED_EXTENSIONS = new Set([
  'exe', 'bat', 'cmd', 'sh', 'bash', 'ps1', 'scr', 'com', 'csh', 'zsh',
  'js', 'mjs', 'jar', 'war', 'class', 'dll', 'so', 'dylib', 'app',
  'vbs', 'vba', 'wsf', 'wsh', 'hta', 'msi', 'reg', 'inf',
  'php', 'phtml', 'php5', 'php7', 'phps', 'asp', 'aspx', 'jsp',
  'py', 'rb', 'pl', 'lua', 'sql', 'db', 'sqlite',
]);

// P0 fix (FE-002): Magic number signatures for file type verification
// Maps MIME type to expected magic bytes at the start of the file
const MAGIC_SIGNATURES = {
  'image/jpeg': [{ offset: 0, bytes: [0xFF, 0xD8, 0xFF] }],
  'image/png': [{ offset: 0, bytes: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A] }],
  'image/gif': [{ offset: 0, bytes: [0x47, 0x49, 0x46, 0x38] }], // GIF8
  'image/webp': [{ offset: 0, bytes: [0x52, 0x49, 0x46, 0x46] }], // RIFF (WebP container)
  'application/pdf': [{ offset: 0, bytes: [0x25, 0x50, 0x44, 0x46] }], // %PDF
};

// P0 fix (FE-002): Sanitize filename — remove path traversal, dangerous chars, limit length
const sanitizeFileName = (name) => {
  if (!name || typeof name !== 'string') return 'file';
  // Remove any path components (prevent directory traversal)
  const baseName = name.replace(/^.*[\\/]/, '');
  // Remove null bytes and control characters (eslint-disable for security regex)
  // eslint-disable-next-line no-control-regex
  const cleaned = baseName.replace(/[\x00-\x1f\x7f]/g, '');
  // Limit length to 255 chars (filesystem limit)
  const truncated = cleaned.length > 255 ? cleaned.substring(0, 255) : cleaned;
  return truncated || 'file';
};

// P0 fix (FE-002): Verify file magic bytes match the claimed MIME type
const verifyMagicBytes = async (file) => {
  const expected = MAGIC_SIGNATURES[file.type];
  if (!expected) return true; // No signature to check for this type (Office docs, text) — rely on MIME + extension

  const header = await file.slice(0, 16).arrayBuffer();
  const bytes = new Uint8Array(header);

  return expected.some(sig => {
    for (let i = 0; i < sig.bytes.length; i += 1) {
      if (bytes[sig.offset + i] !== sig.bytes[i]) return false;
    }
    return true;
  });
};

const ChatWindow = ({ thread = null, currentUser = null, onMessageSent = null, onConnectionAccepted = null, onBack = null }) => {
  const [messages, setMessages] = useState([]);
  const [newMessage, setNewMessage] = useState('');
  const [loading, setLoading] = useState(false);
  const [isSending, setIsSending] = useState(false);
  const [isUploading, setIsUploading] = useState(false);
  const [otherProfile, setOtherProfile] = useState(null);
  const [activeThread, setActiveThread] = useState(thread || null);
  const [messageSearchQuery, setMessageSearchQuery] = useState('');
  const [showMessageSearch, setShowMessageSearch] = useState(false);
  const searchEnabled = useFeatureFlag('message_search_enabled');
  const messagesEndRef = useRef(null);
  const messagesContainerRef = useRef(null);
  const fileInputRef = useRef(null);
  const navigate = useNavigate();
  const location = useLocation();
  const { profile: otherUserProfile } = useProfileById(activeThread?.other_user_id);
  const { isFullyApproved, approvalStatus, isBlocked, userRole } = useAuth();

  const { avatarUrl: peerAvatarUrl } = useAvatar(activeThread?.other_user_id, {
    useSignedUrl: true,
    autoFetch: !!activeThread?.other_user_id,
  });

  // Context from query string (job/event/mentorship)
  const qs = useMemo(() => new URLSearchParams(location.search), [location.search]);
  const ctxJobId = qs.get('job');
  const ctxEventId = qs.get('event');
  const ctxSource = qs.get('source');
  const ctxRelationshipId = qs.get('relationshipId');
  const ctxRequestId = qs.get('requestId');
  const isMentorshipContext = ctxSource === 'mentorship' && (ctxRelationshipId || ctxRequestId);

  // Mentorship relationship state (if applicable)
  const [mentorshipRelationship, setMentorshipRelationship] = useState(null);

  // Fetch mentorship relationship if in mentorship context, then subscribe to realtime changes
  useEffect(() => {
    if (!isMentorshipContext) {
      setMentorshipRelationship(null);
      return;
    }

    let channel = null;
    let cancelled = false;

    const fetchRelationship = async () => {
      try {
        let relationshipId = ctxRelationshipId;

        // Route contract: requestId is legacy navigation metadata. The
        // relationship state that drives the banner must be reconstructed from
        // DB rows, not inferred from the URL alone.
        if (!relationshipId && ctxRequestId) {
          const { data: req, error: reqError } = await supabase
            .from('mentorship_requests')
            .select('mentor_id, mentee_id')
            .eq('id', ctxRequestId)
            .maybeSingle();

          if (reqError) throw reqError;

          if (req?.mentor_id && req?.mentee_id) {
            const { data: rel, error: relError } = await supabase
              .from('mentorship_relationships')
              .select('id')
              .eq('mentor_id', req.mentor_id)
              .eq('mentee_id', req.mentee_id)
              .order('created_at', { ascending: false })
              .limit(1)
              .maybeSingle();

            if (relError) throw relError;
            relationshipId = rel?.id || null;
          }
        }

        if (!relationshipId || cancelled) return;

        const { data, error } = await supabase
          .from('mentorship_relationships')
          .select('id, status, mentor_id, mentee_id, start_date, end_date')
          .eq('id', relationshipId)
          .maybeSingle();

        if (!error && data && !cancelled) {
          setMentorshipRelationship(data);

          channel = supabase
            .channel(`mentorship-rel-${relationshipId}`)
            .on(
              'postgres_changes',
              {
                event: 'UPDATE',
                schema: 'public',
                table: 'mentorship_relationships',
                filter: `id=eq.${relationshipId}`,
              },
              (payload) => {
                if (payload.new && isMountedRef.current) {
                  setMentorshipRelationship((prev) => prev ? { ...prev, ...payload.new } : payload.new);
                }
              }
            )
            .subscribe();
        }
      } catch (err) {
        logger.error('Error fetching mentorship relationship:', err);
      }
    };

    fetchRelationship();

    return () => {
      cancelled = true;
      if (channel) {
        supabase.removeChannel(channel);
      }
    };
  }, [isMentorshipContext, ctxRelationshipId, ctxRequestId]);

  // Scroll to bottom when messages change — scoped to the messages container only.
  // RAF defers one paint so scrollHeight reflects the newly rendered message.
  useEffect(() => {
    const el = messagesContainerRef.current;
    if (!el) return;
    const raf = requestAnimationFrame(() => {
      el.scrollTo({ top: el.scrollHeight, behavior: 'smooth' });
    });
    return () => cancelAnimationFrame(raf);
  }, [messages]);

  const [edge, setEdge] = useState(null);
  const [localAccepted, setLocalAccepted] = useState(false);
  const [isConnected, setIsConnected] = useState(false);
  const [isReconnecting, setIsReconnecting] = useState(false);
  const [cooldownEnd, setCooldownEnd] = useState(null);
  const [cooldownTimer, setCooldownTimer] = useState(null);
  const [isMutatingEdge, setIsMutatingEdge] = useState(false);
  const [showConnectionSuccess, setShowConnectionSuccess] = useState(false);
  const sendingMessageRef = useRef(false);
  const isMountedRef = useRef(true);

  useEffect(() => {
    isMountedRef.current = true;
    return () => {
      isMountedRef.current = false;
    };
  }, []);

  // canSendDerived = expanded/optimistic version of activeThread.can_send.
  // Backend still enforces public.are_connected, so this only affects UX, not security.
  const fromThread = !!(activeThread && activeThread.can_send);  // view / green-dot source
  const fromLocalAccept = !!localAccepted;                        // optimistic, after accept click
  const edgeAccepted = edge && edge.status === 'accepted';        // latest connection row
  const fromRPC = !!isConnected;                                  // result of RPC-based status check
  const canSendDerived = fromThread || fromLocalAccept || !!edgeAccepted || fromRPC;
  const canSendByApproval = !!isFullyApproved && !isBlocked;
  const canSend = canSendByApproval && canSendDerived;

  // Keep local activeThread in sync and ensure dm_threads exists
  useEffect(() => {
    let cancelled = false;
    const ensureThread = async () => {
      try {
        if (!currentUser) return;
        if (!thread) { setActiveThread(null); return; }
        // If we have a thread_id, validate it exists in dm_threads
        if (thread.thread_id) {
          const { data: th } = await supabase
            .from('dm_threads')
            .select('id')
            .eq('id', thread.thread_id)
            .maybeSingle();
          if (th) { if (!cancelled && isMountedRef.current) setActiveThread(thread); return; }
        }
        // If missing or invalid thread_id but we have other_user_id, try to create/resolve
        if (thread.other_user_id) {
          try { await createThread(currentUser.id, thread.other_user_id); } catch(_) { /* ignore */ }
          const { data: resolved } = await supabase
            .from('v_my_dm_threads')
            .select('*')
            .eq('other_user_id', thread.other_user_id)
            .maybeSingle();
          if (!cancelled && isMountedRef.current) setActiveThread(resolved || { other_user_id: thread.other_user_id });
        } else {
          if (!cancelled && isMountedRef.current) setActiveThread(thread);
        }
      } catch (_) {
        if (!cancelled && isMountedRef.current) setActiveThread(thread);
      }
    };
    ensureThread();
    return () => { cancelled = true; };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [thread?.thread_id, thread?.other_user_id, currentUser?.id]);

  useEffect(() => {
    if (!currentUser) return;

    // If we have a thread id, reset state, load messages, and mark the thread as read
    if (activeThread?.thread_id) {
      const threadId = activeThread.thread_id;
      const load = async () => {
        if (!isMountedRef.current) return;
        setLoading(true);
        try {
          // Reset UI to reflect new selection immediately
          if (isMountedRef.current) {
            setMessages([]);
            setOtherProfile(null);
          }
          const { data: pub } = await supabase
            .from('alumni_directory_public')
            .select('id, full_name, avatar_url, current_job_title, company_name, location_city, location_country')
            .eq('id', activeThread.other_user_id)
            .maybeSingle();
          if (pub && isMountedRef.current) {
            setOtherProfile({
              id: pub.id,
              full_name: pub.full_name,
              avatar_url: pub.avatar_url,
              job_title: pub.current_job_title,
              company: pub.company_name,
              location: [pub.location_city, pub.location_country].filter(Boolean).join(', ')
            });
          }

          const sinceISO = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString();
          const msgs = await fetchThreadMessages(threadId, { since: sinceISO });
          if (isMountedRef.current) {
            setMessages(Array.isArray(msgs) ? msgs : []);
          }

          // Mark this thread as read for the current user so unread counts clear
          try {
            await supabase.rpc('dm_mark_thread_read', {
              p_thread_id: threadId,
              p_user_id: currentUser.id,
            });
          } catch (markErr) {
            logger.warn('Failed to mark DM thread as read', markErr);
          }
        } catch (err) {
          logger.error('Error loading thread:', err);
          toast.error('Failed to load messages.');
        } finally {
          if (isMountedRef.current) {
            setLoading(false);
          }
        }
      };

      load();
    }

    // If deep-linked with only other_user_id, load that user's public profile for header
    if (activeThread?.other_user_id && !activeThread?.thread_id) {
      (async () => {
        try {
          const { data: pub } = await supabase
            .from('alumni_directory_public')
            .select('id, full_name, avatar_url, current_job_title, company_name, location_city, location_country')
            .eq('id', activeThread.other_user_id)
            .maybeSingle();
          if (pub) {
            setOtherProfile({
              id: pub.id,
              full_name: pub.full_name,
              avatar_url: pub.avatar_url,
              job_title: pub.current_job_title,
              company: pub.company_name,
              location: [pub.location_city, pub.location_country].filter(Boolean).join(', ')
            });
          }
        } catch (_) {
          // benign: ignore if profile fetch fails
        }
      })();
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [activeThread?.thread_id, activeThread?.other_user_id, currentUser?.id]);

  useDmRealtime(
    activeThread?.thread_id || null,
    useCallback((row, eventType) => {
      // Normalize raw DB row the same way fetchThreadMessages does so
      // MessageBubble always has content / message_type / attachment_url etc.
      const normalized = {
        ...row,
        content:        row.body,
        message_type:   row.metadata?.message_type   ?? 'text',
        attachment_url: row.metadata?.attachment_url  ?? null,
        file_name:      row.metadata?.file_name       ?? null,
        file_size:      row.metadata?.file_size       ?? null,
        mime_type:      row.metadata?.mime_type       ?? null,
      };
      setMessages((prev) => {
        // client_id match: always replace (dedup optimistic send)
        if (normalized.client_id && prev.some((m) => m.client_id === normalized.client_id)) {
          return prev.map((m) => (m.client_id === normalized.client_id ? normalized : m));
        }
        // id match on UPDATE: replace in-place (read_at stamp, body edit, upsert path)
        if (eventType === 'UPDATE' && prev.some((m) => m.id === normalized.id)) {
          return prev.map((m) => (m.id === normalized.id ? normalized : m));
        }
        // id match on INSERT: already in state (shouldn't happen, but guard it)
        if (prev.some((m) => m.id === normalized.id)) return prev;
        return [...prev, normalized];
      });
    }, [])
  );

  // Filter messages by search query
  const filteredMessages = useMemo(() => {
    if (!messageSearchQuery.trim()) return messages;
    const q = messageSearchQuery.toLowerCase();
    return messages.filter((m) => {
      const text = (m.body || m.content || '').toLowerCase();
      const fileName = (m.file_name || '').toLowerCase();
      return text.includes(q) || fileName.includes(q);
    });
  }, [messages, messageSearchQuery]);

  // Check connection status
  const checkConnection = useCallback(async () => {
    if (!currentUser?.id || !activeThread?.other_user_id) {
      if (isMountedRef.current) {
        setIsConnected(false);
      }
      return;
    }
    if (!isMountedRef.current) return;
    try {
      const connected = await checkConnectionStatus(currentUser.id, activeThread.other_user_id);
      if (isMountedRef.current) {
        setIsConnected(connected);
        if (!connected) {
          const cooldown = getDisconnectCooldown(activeThread.other_user_id);
          setCooldownEnd(cooldown);
        } else {
          clearDisconnectCooldown(activeThread.other_user_id);
          setCooldownEnd(null);
        }
      }
    } catch (err) {
      // eslint-disable-next-line no-console
      logger.warn('Failed to check connection status', err);
      if (isMountedRef.current) {
        setIsConnected(false);
      }
    } finally {
      // Connection check complete
    }
  }, [currentUser?.id, activeThread?.other_user_id]);

  // Load current connection edge between users and subscribe to changes (kept same UI behavior)
  useEffect(() => {
    const loadEdge = async () => {
      if (!currentUser?.id || !activeThread?.other_user_id) return;
      try {
        const e = await getLatestEdge(currentUser.id, activeThread.other_user_id);
        if (isMountedRef.current) {
          setEdge(e);
        }
        await checkConnection();
      } catch (err) {
        // eslint-disable-next-line no-console
        logger.warn('Failed to load connection edge', err);
      }
    };
    loadEdge();
  }, [currentUser?.id, activeThread?.other_user_id, checkConnection]);

  const handleFileUpload = async (e) => {
    const file = e.target.files?.[0];
    if (!file) return;

    // Validate file size
    if (file.size > MAX_FILE_SIZE) {
      toast.error(`File too large. Maximum size is 10MB. Your file is ${(file.size / 1024 / 1024).toFixed(1)}MB.`);
      if (fileInputRef.current) fileInputRef.current.value = '';
      return;
    }

    // Validate file type
    if (!ALLOWED_FILE_TYPES.includes(file.type)) {
      toast.error('File type not allowed. Allowed types: Images (JPEG, PNG, GIF), PDF, Word, Excel, Text');
      if (fileInputRef.current) fileInputRef.current.value = '';
      return;
    }

    // P0 fix (FE-002): Block dangerous extensions even if MIME type is spoofed
    const fileExt = file.name.split('.').pop()?.toLowerCase();
    if (fileExt && BLOCKED_EXTENSIONS.has(fileExt)) {
      toast.error('File type not allowed. Executable and script files are blocked.');
      if (fileInputRef.current) fileInputRef.current.value = '';
      return;
    }

    // P0 fix (FE-002): Verify magic bytes match claimed MIME type (prevents MIME spoofing)
    const magicValid = await verifyMagicBytes(file);
    if (!magicValid) {
      toast.error('File content does not match its type. The file may be disguised.');
      if (fileInputRef.current) fileInputRef.current.value = '';
      return;
    }

    if (!activeThread?.thread_id) {
      toast.error('Cannot upload file - no active conversation');
      return;
    }

    if (!canSend) {
      toast.error('Cannot send files - connection required or account not approved');
      return;
    }

    setIsUploading(true);
    try {
      // P0 fix (FE-002): Sanitize filename before using in storage path
      const safeExt = fileExt || 'bin';
      const tenantId = currentUser?.tenant_id;
      if (!tenantId) throw new Error('Tenant not resolved for attachment upload');
      const fileName = buildMessageAttachmentPath(
        tenantId,
        activeThread.thread_id,
        `${Date.now()}.${safeExt}`
      );

      // eslint-disable-next-line no-unused-vars
      const { data: uploadData, error: uploadError } = await supabase.storage
        .from('message-attachments')
        .upload(fileName, file, {
          cacheControl: '3600',
          upsert: false
        });

      if (uploadError) throw uploadError;

      // P0 fix (FE-002): Use sanitized filename in message metadata.
      // The message-attachments bucket is private, so the client renders it via
      // a signed URL using the stored file_path.
      const safeDisplayName = sanitizeFileName(file.name);
      await sendDmMessage(activeThread.thread_id, `Sent: ${safeDisplayName}`, {
        message_type: 'file',
        file_path: fileName,
        file_name: safeDisplayName,
        file_size: file.size,
        mime_type: file.type
      });

      toast.success('File sent');
      if (typeof onMessageSent === 'function') {
        onMessageSent();
      }
    } catch (err) {
      logger.error('Error uploading file:', err);
      toast.error('Failed to upload file: ' + (err.message || 'Unknown error'));
    } finally {
      setIsUploading(false);
      if (fileInputRef.current) fileInputRef.current.value = '';
    }
  };

  const handleSendMessage = async (e) => {
    if (e && typeof e.preventDefault === 'function') e.preventDefault();
    if (isSending || sendingMessageRef.current) return;
    if (!newMessage.trim() || !currentUser || !activeThread?.thread_id) return;
    if (isBlocked) {
      toast.error('Your account is restricted and cannot send messages');
      return;
    }
    if (!isFullyApproved) {
      toast.error(
        approvalStatus === 'pending'
          ? 'Your account is pending approval. You can read messages but cannot send new ones yet.'
          : 'You are not allowed to send messages yet.'
      );
      return;
    }
    if (!canSendDerived) {
      toast.error('You must be connected to send messages.');
      return;
    }

    try {
      setIsSending(true);
      sendingMessageRef.current = true;

      const toSend = newMessage.trim();
      // Clear form immediately; rely on realtime delivery
      setNewMessage('');

      try {
        await sendDmMessage(activeThread.thread_id, toSend);
      } catch (err) {
        logger.error('send_dm_message error', err);
        // If not a participant, try to ensure the thread then retry once
        if (err?.message && /Not a participant/i.test(err.message) && activeThread?.other_user_id) {
          try {
            const ensuredId = await ensureDmThreadWith(activeThread.other_user_id);
            if (ensuredId && ensuredId !== activeThread.thread_id) {
              const { data: found } = await supabase
                .from('v_my_dm_threads')
                .select('*')
                .eq('thread_id', ensuredId)
                .maybeSingle();
              if (found) setActiveThread(found);
            }
            await sendDmMessage(ensuredId || activeThread.thread_id, toSend);
          } catch (retryErr) {
            logger.error('retry send_dm_message error', retryErr);
            toast.error(mapDmErrorToMessage(retryErr));
            return;
          }
        } else {
          toast.error(mapDmErrorToMessage(err));
          return;
        }
      }

      if (typeof onMessageSent === 'function') {
        try { onMessageSent(); } catch (_) { /* no-op */ }
      }
    } catch (err) {
      // eslint-disable-next-line no-console
      logger.error('Error sending message:', err);
      toast.error(mapDmErrorToMessage(err));
    } finally {
      setIsSending(false);
      sendingMessageRef.current = false;
    }
  };

  const formatMessageDate = (dateString) => {
    const date = new Date(dateString);
    return format(date, 'h:mm a');
  };

  // Cooldown timer effect
  useEffect(() => {
    if (!cooldownEnd) {
      setCooldownTimer(null);
      return;
    }
    const updateTimer = () => {
      const now = Date.now();
      if (now >= cooldownEnd) {
        setCooldownEnd(null);
        setCooldownTimer(null);
        clearDisconnectCooldown(activeThread?.other_user_id);
      } else {
        setCooldownTimer(formatCooldownTime(cooldownEnd));
      }
    };
    updateTimer();
    const interval = setInterval(updateTimer, 60000);
    return () => clearInterval(interval);
  }, [cooldownEnd, activeThread?.other_user_id]);

  const handleReconnect = async () => {
    if (!currentUser?.id || !activeThread?.other_user_id || isReconnecting || cooldownEnd || !isFullyApproved) return;
    if (!isMountedRef.current) return;
    setIsReconnecting(true);
    try {
      await idempotentConnect(currentUser.id, activeThread.other_user_id);
      toast.success('Connection request sent');
      await Promise.all([
        checkConnection(),
        (async () => {
          const { data: updated } = await supabase
            .from('v_my_dm_threads')
            .select('*')
            .eq('other_user_id', activeThread.other_user_id)
            .maybeSingle();
          if (updated && isMountedRef.current) setActiveThread(updated);
        })()
      ]);
    } catch (err) {
      // eslint-disable-next-line no-console
      logger.error('Failed to reconnect:', err);
      toast.error('Failed to send connection request');
    } finally {
      if (isMountedRef.current) {
        setIsReconnecting(false);
      }
    }
  };

  const displayName = (
    otherProfile?.full_name ||
    otherUserProfile?.full_name ||
    activeThread?.other_user_name ||
    ''
  ).trim();
  const headerAvatarUrl = peerAvatarUrl || otherUserProfile?.avatar_url || otherProfile?.avatar_url || null;

  if (!activeThread?.thread_id && activeThread?.other_user_id) {
    // Show header for the selected peer even if the DM thread is not created yet
    return (
      <div className="flex-1 flex flex-col bg-white">
        {(otherProfile || displayName) && (
          <div className="bg-white border-b border-gray-200 p-4 flex items-center sticky top-0 z-10">
            <div className="flex items-center space-x-3">
              {/* Mobile back */}
              <button
                type="button"
                onClick={() => onBack && onBack()}
                className="md:hidden mr-1 p-2 rounded-lg hover:bg-gray-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500"
                aria-label="Back to conversations"
              >
                <ArrowLeftIcon className="w-5 h-5 text-gray-700" />
              </button>
              <AvatarComponent src={headerAvatarUrl} alt={displayName || 'Contact'} size={40} />
              <div>
                <h3 className="text-lg font-medium text-gray-900">{displayName || 'Conversation'}</h3>
                {(otherProfile?.job_title || otherProfile?.company) && (
                  <p className="text-sm text-gray-500">
                    {[otherProfile?.job_title, otherProfile?.company].filter(Boolean).join(' at ')}
                  </p>
                )}
              </div>
            </div>
          </div>
        )}

        {/* Empty messages area */}
        <div className="flex-1 p-4 flex items-center justify-center">
          <div className="text-center">
            <ChatBubbleLeftRightIcon className="w-12 h-12 text-gray-300 mb-3" />
            <p className="text-gray-500">No conversation yet. The thread will appear once a connection is established.</p>
          </div>
        </div>

        {/* Connection banner without thread */}
        {!canSendDerived && (
          <div className="p-2 bg-yellow-50 border-t border-yellow-200">
            <div className="px-2 text-yellow-800 text-sm font-medium">Connection required to send messages.</div>
          </div>
        )}
      </div>
    );
  }

  return (
    <div className="flex-1 flex flex-col bg-white min-h-0">
      {/* Header with recipient info */}
      {(otherProfile || displayName) && (
        <div className="bg-white border-b border-gray-200 p-4 flex items-center sticky top-0 z-10">
          <div className="flex items-center space-x-3">
            {/* Mobile back */}
            <button
              type="button"
              onClick={() => onBack && onBack()}
              className="md:hidden mr-1 p-2 rounded-lg hover:bg-gray-100 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500"
              aria-label="Back to conversations"
            >
              <ArrowLeftIcon className="w-5 h-5 text-gray-700" />
            </button>
            <AvatarComponent src={headerAvatarUrl} alt={displayName || 'Contact'} size={40} />
            <div>
              <div className="flex items-center gap-2 flex-wrap">
                <h3 className="text-lg font-medium text-gray-900 flex flex-col sm:flex-row sm:items-center sm:gap-3">
                  <span className="truncate">
                    {activeThread.other_user_full_name || otherProfile?.full_name || displayName || 'User'}
                  </span>
                  {(
                    activeThread.other_user_role === 'employer' ||
                    ['alumni', 'student', 'admin', 'super_admin'].includes(userRole)
                  ) && (
                    <button
                      type="button"
                      className="text-sm text-ocean-600 hover:text-ocean-700 font-medium"
                      onClick={() => {
                        if (activeThread.other_user_role === 'employer') {
                          navigate(buildCompanyPath(activeThread.other_user_id));
                        } else {
                          navigate(buildProfilePath(activeThread.other_user_id));
                        }
                      }}
                    >
                      {activeThread.other_user_role === 'employer' ? 'View Company' : 'View Profile'}
                    </button>
                  )}
                </h3>
                {isMentorshipContext && mentorshipRelationship && (
                  <span className="inline-flex items-center rounded-full bg-purple-100 px-2.5 py-0.5 text-xs font-semibold text-purple-800">
                    🤝 Mentorship · {currentUser?.id === mentorshipRelationship.mentor_id ? 'Your Mentee' : 'Your Mentor'}
                  </span>
                )}
              {/* Task 3: Back to Mentorship link */}
              {isMentorshipContext && (
                <button
                  type="button"
                  onClick={() => navigate(-1)}
                  className="inline-flex items-center gap-1 text-xs text-purple-600 hover:text-purple-800 font-medium transition-colors"
                  aria-label="Back to mentorship page"
                >
                  <ArrowLeftIcon className="w-3.5 h-3.5" aria-hidden="true" />
                  Back to Mentorship
                </button>
              )}
              </div>
              {activeThread.other_user_role === 'employer' ? (
                <p className="text-sm text-gray-500">
                  {activeThread.other_user_company || otherProfile?.company || 'Company'}
                </p>
              ) : (
                (otherProfile?.job_title || otherProfile?.company) && (
                  <p className="text-sm text-gray-500">
                    {[otherProfile?.job_title, otherProfile?.company]
                      .filter(Boolean)
                      .join(' at ')}
                  </p>
                )
              )}
              {/* Context chips */}
              {(ctxJobId || ctxEventId) && (
                <div className="mt-1 flex items-center gap-2">
                  {ctxJobId && (
                    <button onClick={() => navigate(buildJobPath(ctxJobId))} className="px-2 py-0.5 rounded-full bg-ocean-50 text-ocean-700 text-xs border border-ocean-200 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2">Job: {ctxJobId}</button>
                  )}
                  {ctxEventId && (
                    <button onClick={() => navigate(`/events/${ctxEventId}`)} className="px-2 py-0.5 rounded-full bg-green-50 text-green-700 text-xs border border-green-200">Event: {ctxEventId}</button>
                  )}
                </div>
              )}
            </div>
          </div>
          {/* Search toggle */}
          {searchEnabled && (
            <div className="ml-auto flex items-center">
              {showMessageSearch ? (
                <div className="flex items-center gap-1">
                  <input
                    type="text"
                    value={messageSearchQuery}
                    onChange={(e) => setMessageSearchQuery(e.target.value)}
                    placeholder="Search messages..."
                    className="w-40 sm:w-56 px-2 py-1 text-sm border rounded focus:outline-none focus:ring-2 focus:ring-ocean-500"
                    aria-label="Search messages"
                    autoFocus
                  />
                  <button
                    onClick={() => { setShowMessageSearch(false); setMessageSearchQuery(''); }}
                    className="p-1 rounded hover:bg-gray-100"
                    aria-label="Close search"
                  >
                    <XMarkIcon className="w-4 h-4 text-gray-500" />
                  </button>
                </div>
              ) : (
                <button
                  onClick={() => setShowMessageSearch(true)}
                  className="p-2 rounded hover:bg-gray-100"
                  aria-label="Search messages"
                  title="Search messages"
                >
                  <MagnifyingGlassIcon className="w-5 h-5 text-gray-500" />
                </button>
              )}
            </div>
          )}
        </div>
      )}

      {/* Mentorship ended banner */}
      {isMentorshipContext && mentorshipRelationship && mentorshipRelationship.status !== 'active' && (
        <div className="bg-blue-50 border-b border-blue-200 p-3">
          <div className="flex items-start gap-2 px-2">
            <svg className="w-5 h-5 text-blue-600 flex-shrink-0 mt-0.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M13 16h-1v-4h-1m1-4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z" />
            </svg>
            <div className="flex-1 text-sm">
              <p className="font-medium text-blue-900">
                {mentorshipRelationship.status === 'ended_by_system'
                  ? 'This mentorship was ended by the platform'
                  : mentorshipRelationship.status === 'completed'
                  ? 'This mentorship has been completed'
                  : 'This mentorship has ended'}
              </p>
              <p className="text-blue-700 mt-1">
                You can still view past messages, but this mentorship is no longer active.
              </p>
            </div>
          </div>
        </div>
      )}

      {/* Task 5: Connection success checkmark banner */}
      {showConnectionSuccess && (
        <div
          className="mx-4 mt-3 flex items-center gap-2 rounded-lg border border-green-200 bg-green-50 px-3 py-2 text-sm font-medium text-green-700 animate-fade-down"
          role="status"
          aria-live="polite"
        >
          <svg className="w-4 h-4 text-green-600 flex-shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
            <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M5 13l4 4L19 7" />
          </svg>
          Mentorship connection ready
        </div>
      )}

      {/* Messages - with aria-live for screen reader announcements */}
      <div
        ref={messagesContainerRef}
        className={`flex-1 min-h-0 overflow-y-auto p-4 space-y-4 ${isMentorshipContext && mentorshipRelationship && mentorshipRelationship.status !== 'active' ? 'opacity-60 bg-gray-50' : ''}`}
        role="log"
        aria-label="Conversation messages"
        aria-live="polite"
        aria-relevant="additions"
      >
        {loading ? (
          <div className="flex justify-center items-center h-full" role="status" aria-label="Loading messages">
            <div className="text-center">
              <div className="spinner spinner-lg mx-auto mb-3" aria-hidden="true"></div>
              <p className="text-gray-500">Loading messages...</p>
            </div>
          </div>
        ) : messages.length > 0 ? (
          <>
            {/* Screen reader announcement for new messages */}
            <div className="sr-only" aria-live="assertive" aria-atomic="true">
              {filteredMessages.length > 0 && `${filteredMessages.length} messages in conversation`}
            </div>
            {messageSearchQuery && (
              <div className="px-4 py-2 bg-gray-50 border-b text-xs text-gray-600">
                {filteredMessages.length} result{filteredMessages.length !== 1 ? 's' : ''} for &quot;{messageSearchQuery}&quot;
              </div>
            )}
            {filteredMessages.map((message, index) => (
              <MessageBubble
                key={message.id}
                message={{ ...message, content: message.content ?? message.body }}
                isOwn={message.sender_id === currentUser?.id}
                timestamp={formatMessageDate(message.created_at)}
                readStatus={message.sender_id === currentUser?.id && !!message.read_at}
                readAt={message.read_at || null}
                aria-label={`Message ${index + 1} of ${filteredMessages.length}`}
              />
            ))}
            <div ref={messagesEndRef} aria-hidden="true" />
          </>
        ) : (
          <div className="flex flex-col items-center justify-center h-64 text-center" role="status">
            <ChatBubbleLeftRightIcon className="w-12 h-12 text-gray-300 mb-3" aria-hidden="true" />
            <p className="text-gray-500">
              {messageSearchQuery ? `No messages match "${messageSearchQuery}"` : 'No messages yet. Start the conversation!'}
            </p>
          </div>
        )}
      </div>

      {/* Connection banners */}
      {!canSendDerived && activeThread?.thread_id && (
        <div
          className="p-3 bg-yellow-50 border-t border-yellow-200"
          role="alert"
          aria-live="polite"
        >
          <div className="flex items-center gap-3 px-2">
            <ExclamationTriangleIcon className="w-5 h-5 text-yellow-600 flex-shrink-0" aria-hidden="true" />
            <div className="flex-1">
              {edge?.status === 'pending' && edge.recipient_id === currentUser?.id ? (
                <div className="flex items-center justify-between">
                  <div className="text-yellow-800 text-sm font-medium">This user requested to connect.</div>
                  <div className="flex items-center gap-2">
                    <button
                      className="px-3 py-1 text-xs rounded bg-green-600 text-white hover:bg-green-700 disabled:opacity-50 disabled:cursor-not-allowed"
                      disabled={isMutatingEdge || !isFullyApproved}
                      onClick={async () => {
                        if (!isFullyApproved) {
                          toast.error('Your account must be approved before accepting connections.');
                          return;
                        }
                        setIsMutatingEdge(true);
                        try {
                          await acceptPending(currentUser.id, activeThread.other_user_id);
                          setLocalAccepted(true);
                          if (onConnectionAccepted) {
                            onConnectionAccepted(activeThread.other_user_id);
                          }
                          await checkConnection();
                          toast.success('Connection accepted');
                          if (isMentorshipContext) {
                            setShowConnectionSuccess(true);
                            setTimeout(() => { if (isMountedRef.current) setShowConnectionSuccess(false); }, 3000);
                          }
                        } catch (err) {
                          logger.error(err);
                          toast.error('Failed to accept connection. Please try again.');
                        } finally {
                          if (isMountedRef.current) setIsMutatingEdge(false);
                        }
                      }}
                      aria-label="Accept connection request"
                    >{isMutatingEdge ? 'Accepting...' : 'Accept'}</button>
                    <button
                      className="px-3 py-1 text-xs rounded bg-red-600 text-white hover:bg-red-700 disabled:opacity-50 disabled:cursor-not-allowed"
                      disabled={isMutatingEdge}
                      onClick={async () => {
                        setIsMutatingEdge(true);
                        try {
                          await declinePending(currentUser.id, activeThread.other_user_id);
                          toast('Request rejected');
                          await checkConnection();
                        } catch (err) {
                          logger.error(err);
                          toast.error('Failed to reject connection. Please try again.');
                        } finally {
                          if (isMountedRef.current) setIsMutatingEdge(false);
                        }
                      }}
                      aria-label="Reject connection request"
                    >{isMutatingEdge ? 'Declining...' : 'Reject'}</button>
                  </div>
                </div>
              ) : edge?.status === 'pending' && edge.requester_id === currentUser?.id ? (
                <div className="flex items-center justify-between">
                  <div className="text-yellow-800 text-sm font-medium">Connection request pending approval.</div>
                  <button
                    className="px-3 py-1 text-xs rounded bg-gray-200 text-gray-700 hover:bg-gray-300 disabled:opacity-50 disabled:cursor-not-allowed"
                    disabled={isMutatingEdge}
                    onClick={async () => {
                      setIsMutatingEdge(true);
                      try {
                        await cancelPending(currentUser.id, activeThread.other_user_id);
                        await checkConnection();
                        toast('Request canceled');
                      } catch (err) {
                        logger.error(err);
                        toast.error('Failed to cancel request. Please try again.');
                      } finally {
                        if (isMountedRef.current) setIsMutatingEdge(false);
                      }
                    }}
                    aria-label="Cancel connection request"
                  >{isMutatingEdge ? 'Canceling...' : 'Cancel Request'}</button>
                </div>
              ) : edge?.status === 'removed' || edge?.status === 'declined' || !isConnected ? (
                <div className="flex items-center justify-between">
                  <div>
                    <div className="text-yellow-800 text-sm font-medium">You are disconnected from this user.</div>
                    <div className="text-yellow-700 text-xs mt-0.5">Message history is read-only. Reconnect to continue messaging.</div>
                  </div>
                  <button
                    className="px-3 py-1.5 text-sm rounded bg-ocean-600 text-white hover:bg-ocean-700 flex items-center gap-1.5 disabled:opacity-50 disabled:cursor-not-allowed"
                    onClick={handleReconnect}
                    disabled={isReconnecting || !!cooldownEnd || !isFullyApproved}
                    aria-label={
                      !isFullyApproved
                        ? 'Pending approval – cannot reconnect yet'
                        : cooldownEnd
                          ? `Reconnect available in ${cooldownTimer}`
                          : 'Reconnect with this user'
                    }
                    title={
                      !isFullyApproved
                        ? 'Your account is pending approval. You can browse but cannot send new connection requests yet.'
                        : cooldownEnd
                          ? `You can reconnect in ${cooldownTimer}`
                          : ''
                    }
                  >
                    <UserPlusIcon className="w-4 h-4" aria-hidden="true" />
                    {!isFullyApproved
                      ? 'Pending approval – cannot reconnect'
                      : isReconnecting
                        ? 'Sending...'
                        : cooldownEnd
                          ? `Wait ${cooldownTimer}`
                          : 'Reconnect'}
                  </button>
                </div>
              ) : (
                <div className="flex items-center justify-between">
                  <div className="text-yellow-800 text-sm font-medium">Connection required to send messages.</div>
                  <button
                    className="px-3 py-1.5 text-sm rounded bg-ocean-600 text-white hover:bg-ocean-700 flex items-center gap-1.5"
                    onClick={handleReconnect}
                    disabled={!isFullyApproved}
                    aria-label={
                      !isFullyApproved
                        ? 'Pending approval – cannot send connection request'
                        : 'Request connection'
                    }
                  >
                    <UserPlusIcon className="w-4 h-4" aria-hidden="true" />
                    {isFullyApproved ? 'Request Connection' : 'Pending approval'}
                  </button>
                </div>
              )}
            </div>
          </div>
        </div>
      )}

      {/* Message Input */}
      <div className="p-4 border-t border-gray-200 bg-white sticky bottom-0 safe-bottom">
        {/* Task 6: Ended mentorship — replace input with notice */}
        {isMentorshipContext && mentorshipRelationship && mentorshipRelationship.status !== 'active' ? (
          <p className="py-3 text-center text-sm text-gray-500">
            This mentorship has ended. No new messages can be sent.
          </p>
        ) : (
        <form
          onSubmit={(e) => { e.preventDefault(); if (!isSending) handleSendMessage(e); }}
          className="flex items-end space-x-2"
          aria-label="Send a message"
        >
          {/* File upload button */}
          <input
            type="file"
            ref={fileInputRef}
            onChange={handleFileUpload}
            className="hidden"
            accept="image/jpeg,image/png,image/gif,image/webp,application/pdf,.pdf,.doc,.docx,.xls,.xlsx,.txt"
            disabled={!canSend || isUploading}
          />
          <button
            type="button"
            onClick={() => fileInputRef.current?.click()}
            disabled={!canSend || isUploading}
            aria-label="Attach file"
            title="Attach file (max 10MB) - Images (JPG, PNG, GIF), PDF, Word, Excel, Text files allowed"
            className="p-3 rounded-lg text-gray-500 hover:text-ocean-600 hover:bg-ocean-50 disabled:opacity-50 disabled:cursor-not-allowed transition-colors relative group"
          >
            {isUploading ? (
              <div className="spinner spinner-sm" aria-hidden="true" />
            ) : (
              <PaperClipIcon className="w-5 h-5" aria-hidden="true" />
            )}
            {/* Tooltip */}
            <span className="absolute bottom-full left-1/2 transform -translate-x-1/2 mb-2 px-2 py-1 bg-gray-800 text-white text-xs rounded opacity-0 group-hover:opacity-100 transition-opacity whitespace-nowrap pointer-events-none z-10">
              Max 10MB • Images, PDF, Office docs
            </span>
          </button>

          <div className="flex-1">
            <label htmlFor="message-input" className="sr-only">
              Type your message
            </label>
            <div className="relative">
              <ToneAssistant
                value={newMessage}
                onChange={setNewMessage}
                context={isMentorshipContext ? 'mentorship_request' : 'direct_message'}
                placeholder={
                  !isFullyApproved
                    ? 'Messaging is locked until your account is approved.'
                    : canSendDerived
                      ? 'Type a message...'
                      : 'Cannot send messages - connection required'
                }
                rows={1}
                className={!canSend ? 'opacity-50' : ''}
                disabled={!canSend}
                ariaLabel="Type a message"
              />
            </div>
          </div>
          <button
            type="submit"
            data-testid="message-send-button"
            disabled={!newMessage.trim() || !canSend || isSending}
            aria-label={isSending ? 'Sending message...' : 'Send message'}
            aria-busy={isSending}
            title={
              !isFullyApproved
                ? 'Your account must be approved before you can send messages.'
                : !canSendDerived
                  ? 'Send a connection request to start messaging.'
                  : ''
            }
            className="btn-ocean p-3 rounded-lg disabled:opacity-50 disabled:cursor-not-allowed tap-target"
          >
            {isSending ? (
              <div className="spinner spinner-sm" aria-hidden="true" />
            ) : (
              <PaperAirplaneIcon className="w-5 h-5" aria-hidden="true" />
            )}
          </button>
        </form>
        )}

        {/* Status announcement for screen readers */}
        <div className="sr-only" aria-live="polite" aria-atomic="true">
          {isSending && 'Sending message...'}
          {isUploading && 'Uploading file...'}
        </div>
        {!isFullyApproved && (
          <p className="mt-1 text-xs text-yellow-700" role="note">
            {approvalStatus === 'pending'
              ? 'Your account is pending approval. You can read messages but cannot send new ones yet.'
              : 'You are not allowed to send new messages yet. Please contact an administrator.'}
          </p>
        )}
        {/* Task 4: Professional tone note */}
        {isMentorshipContext && isFullyApproved && canSendDerived && (
          <p id="mentorship-tone-note" className="mt-1 text-xs text-purple-600" role="note">
            💡 Keep messages professional and respectful
          </p>
        )}
        {!isMentorshipContext && isFullyApproved && canSendDerived && (
          <p className="mt-1 text-xs text-gray-500" role="note">
            File attachments: max 10MB (Images, PDF, Word, Excel, Text)
          </p>
        )}
      </div>
    </div>
  );
};

ChatWindow.propTypes = {
  thread: PropTypes.shape({
    thread_id: PropTypes.string,
    other_user_id: PropTypes.string,
    other_user_name: PropTypes.string,
    other_user_full_name: PropTypes.string,
    other_user_role: PropTypes.string,
    other_user_company: PropTypes.string,
    can_send: PropTypes.bool,
  }),
  currentUser: PropTypes.shape({
    id: PropTypes.string,
    email: PropTypes.string,
    role: PropTypes.string,
  }),
  onMessageSent: PropTypes.func,
  onConnectionAccepted: PropTypes.func,
  onBack: PropTypes.func,
};

export default ChatWindow;
