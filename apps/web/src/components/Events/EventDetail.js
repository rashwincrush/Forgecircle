import React, { useState, useEffect, useMemo, useRef, useCallback } from 'react';
import { useParams, useNavigate, Link, useSearchParams } from 'react-router-dom';
import { useQueryClient } from '@tanstack/react-query';
import { supabase } from '../../utils/supabase';
import { sanitizeUrl } from '../../utils/sanitize';
import { validateFileMagicBytes } from '../../utils/fileValidation';
import logger from '../../utils/logger';
import { buildEventImagePath } from '../../utils/storagePath';
import { format, parseISO } from 'date-fns';
import { utcToZonedTime } from 'date-fns-tz';
import { ArrowLeft, Edit, Trash2, Calendar, Clock, MapPin, Tag, Users, CheckCircle, BarChart2, Star } from 'lucide-react';
import SocialShareButtons from '../common/SocialShareButtons';
import ImageWithFallback from '../common/ImageWithFallback';
import { useEvent, useMyRsvp, useMyFeedback, useOrganizer, useEventComputedFlags } from '../../hooks/useEventData';
import { useAuth } from '../../contexts/AuthContext';
import { useApproval } from '../../hooks/useApproval';
import { downloadCSV } from '../../utils/csv';
import { toast } from 'react-hot-toast';
import { confirmEventRsvp } from '../../utils/emailService';
import { notifyEventFeedbackSubmitted } from '../../utils/emailService';
import {
  useEventPaymentInfo,
  useMyEventPaymentRecord,
  useSubmitEventPayment,
  paymentStatusLabels,
  paymentStatusColors,
} from '../../hooks/usePayments';
import { useFeatureFlagChecker } from '../../hooks/useFeatureFlag';
import LinkedGivingWidget from '../AlumniGiving/LinkedGivingWidget';
import EventGroupsLinker from './EventGroupsLinker';
import { useAlumniGivingItemsForEntity } from '../../hooks/useAlumniGiving';
import { captureException } from '../../utils/sentry';
import { trapFocus } from '../../utils/a11y';

// EVP-009: Multi-currency symbol map
const CURRENCY_SYMBOLS = {
  INR: '₹',
  USD: '$',
  EUR: '€',
  GBP: '£',
  AED: 'د.إ',
  SGD: 'S$',
  AUD: 'A$',
  CAD: 'C$',
  JPY: '¥',
};

function formatCurrency(amount, currency) {
  const symbol = CURRENCY_SYMBOLS[currency] || (currency ? `${currency} ` : '');
  return `${symbol}${amount ?? 0}`;
}

// EVP-007: Generate a downloadable receipt as an HTML file
function generatePaymentReceiptHTML(event, paymentInfo, myPaymentRecord, paymentStatus) {
  const dateStr = new Date().toLocaleString();
  const receiptId = myPaymentRecord?.id?.slice(0, 8) || 'N/A';
  return `<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>Payment Receipt - ${event?.title || 'Event'}</title>
<style>
  body { font-family: -apple-system, sans-serif; max-width: 600px; margin: 40px auto; padding: 20px; color: #333; }
  h1 { font-size: 20px; border-bottom: 2px solid #111b2e; padding-bottom: 8px; }
  .row { display: flex; justify-content: space-between; padding: 6px 0; border-bottom: 1px solid #eee; }
  .label { color: #666; font-size: 13px; }
  .value { font-weight: 600; font-size: 13px; text-align: right; }
  .footer { margin-top: 30px; font-size: 11px; color: #999; text-align: center; }
</style></head><body>
  <h1>Payment Receipt</h1>
  <div class="row"><span class="label">Receipt ID</span><span class="value">#${receiptId}</span></div>
  <div class="row"><span class="label">Event</span><span class="value">${event?.title || 'N/A'}</span></div>
  <div class="row"><span class="label">Amount</span><span class="value">${formatCurrency(paymentInfo?.amount, paymentInfo?.currency)}</span></div>
  <div class="row"><span class="label">Status</span><span class="value">${paymentStatus}</span></div>
  <div class="row"><span class="label">Reference</span><span class="value">${myPaymentRecord?.proof_reference || 'N/A'}</span></div>
  <div class="row"><span class="label">Submitted</span><span class="value">${myPaymentRecord?.created_at ? new Date(myPaymentRecord.created_at).toLocaleString() : 'N/A'}</span></div>
  <div class="row"><span class="label">Verified</span><span class="value">${myPaymentRecord?.verified_at ? new Date(myPaymentRecord.verified_at).toLocaleString() : 'N/A'}</span></div>
  <div class="footer">Generated on ${dateStr} — ForgeCircle</div>
</body></html>`;
}

function downloadReceipt(event, paymentInfo, myPaymentRecord, paymentStatus) {
  const html = generatePaymentReceiptHTML(event, paymentInfo, myPaymentRecord, paymentStatus);
  const blob = new Blob([html], { type: 'text/html' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = `receipt-${event?.title?.replace(/[^a-z0-9]/gi, '-').toLowerCase() || 'event'}-${(myPaymentRecord?.id || 'unknown').slice(0, 8)}.html`;
  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);
  URL.revokeObjectURL(url);
}

const EventDetail = () => {
  const { id } = useParams();
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { user, isAdmin, getUserRole } = useAuth();
  // eslint-disable-next-line no-unused-vars
  const userRole = typeof getUserRole === 'function' ? getUserRole() : null;
  const { isApproved } = useApproval();
  const isMountedRef = useRef(true);
  const istZone = 'Asia/Kolkata';
  const imageModalRef = useRef(null);
  const deleteModalRef = useRef(null);
  const attendeesModalRef = useRef(null);

  useEffect(() => {
    isMountedRef.current = true;
    return () => {
      isMountedRef.current = false;
    };
  }, []);

  // Data fetching with React Query
  const { data: event, isLoading } = useEvent(id);
  const { data: myRsvp, refetch: refetchRsvp } = useMyRsvp(id);
  const { data: myFeedback, refetch: refetchFeedback } = useMyFeedback(id);
  const { data: organizer } = useOrganizer(id);

  // Local state
  const [error, setError] = useState('');
  const [rsvpLoading, setRsvpLoading] = useState(false);
  const [loading, setLoading] = useState(false);
  const [, setShowRsvpSuccess] = useState(false);
  const [feedbackRating, setFeedbackRating] = useState(0);
  const [feedbackComment, setFeedbackComment] = useState('');
  const [showLoginPrompt, setShowLoginPrompt] = useState(false);
  const [attendees, setAttendees] = useState([]);
  const [attendeesOpen, setAttendeesOpen] = useState(false);
  const [rsvpBanner, setRsvpBanner] = useState(false);
  const [feedbackSubmitted, setFeedbackSubmitted] = useState(false);
  const [showImageModal, setShowImageModal] = useState(false);
  const [showDeleteModal, setShowDeleteModal] = useState(false);
  const [exportingVolunteers, setExportingVolunteers] = useState(false);
  const [volunteerInterest, setVolunteerInterest] = useState(false);
  const [volunteerSaving, setVolunteerSaving] = useState(false);
  const [isAtCapacity, setIsAtCapacity] = useState(false);

  // ─── Tab navigation (Event workspace) — must be before any early returns ───
  const [searchParams, setSearchParams] = useSearchParams();
  const activeTab = searchParams.get('tab') || 'overview';
  const setTab = useCallback((tab) => {
    const next = new URLSearchParams(searchParams);
    if (tab === 'overview') next.delete('tab');
    else next.set('tab', tab);
    setSearchParams(next, { replace: true });
  }, [searchParams, setSearchParams]);

  useEffect(() => {
    if (showImageModal && imageModalRef.current) {
      const cleanup = trapFocus(imageModalRef.current);
      return cleanup;
    }
  }, [showImageModal]);

  useEffect(() => {
    if (showDeleteModal && deleteModalRef.current) {
      const cleanup = trapFocus(deleteModalRef.current);
      return cleanup;
    }
  }, [showDeleteModal]);

  useEffect(() => {
    if (attendeesOpen && attendeesModalRef.current) {
      const cleanup = trapFocus(attendeesModalRef.current);
      return cleanup;
    }
  }, [attendeesOpen]);

  // Payment state
  const [paymentReference, setPaymentReference] = useState('');
  const [paymentNotes, setPaymentNotes] = useState('');
  const [paymentSubmitting, setPaymentSubmitting] = useState(false);
  // EVP-010: Proof file upload state
  const [proofFile, setProofFile] = useState(null);
  const [proofUploading, setProofUploading] = useState(false);

  // Payment proof file handler with validation (type + size + magic bytes)
  const MAX_PROOF_SIZE = 5 * 1024 * 1024; // 5MB
  const ALLOWED_PROOF_TYPES = ['image/jpeg', 'image/png', 'image/webp', 'image/gif', 'application/pdf'];
  const handleProofFileChange = async (e) => {
    const file = e.target.files?.[0] || null;
    if (!file) { setProofFile(null); return; }
    if (file.size > MAX_PROOF_SIZE) {
      toast.error('Proof file too large (max 5MB).');
      e.target.value = '';
      return;
    }
    const magic = await validateFileMagicBytes(file, ALLOWED_PROOF_TYPES);
    if (!magic.valid) {
      toast.error(magic.error || 'Invalid file type for payment proof.');
      e.target.value = '';
      return;
    }
    setProofFile(file);
  };

  // Payment data
  const { data: paymentInfo } = useEventPaymentInfo(id);
  const { data: myPaymentRecord, refetch: refetchMyPayment } = useMyEventPaymentRecord(id);
  const submitPaymentMutation = useSubmitEventPayment();
  const isEnabled = useFeatureFlagChecker();
  const mockPaymentsEnabled = isEnabled('mock_payments_enabled') || isEnabled('payments_mock_mode_enabled');
  const hubEnabled = isEnabled('alumni_giving_enabled');
  const { data: hubItems } = useAlumniGivingItemsForEntity('event', id);
  const hasHubItem = hubEnabled && (hubItems || []).length > 0;

  const isPaidEvent = !!paymentInfo && paymentInfo.payment_mode !== 'none';
  const paymentStatus = myPaymentRecord?.status || 'not_required';

  useEffect(() => {
    if (!showImageModal) return;
    const handleKeyDown = (e) => {
      if (e.key === 'Escape') {
        setShowImageModal(false);
      }
    };
    window.addEventListener('keydown', handleKeyDown);
    return () => window.removeEventListener('keydown', handleKeyDown);
  }, [showImageModal]);

  // Computed values
  const { startISO, endISO, eventStarted, eventEnded } = useEventComputedFlags(event);
  const rsvpStatusVal = myRsvp?.attendance_status?.toLowerCase() || '';
  const iAmWaitlisted = myRsvp?.is_waitlisted === true;
  const iAmAttendee = ['going', 'attended', 'checked_in', 'attending'].includes(rsvpStatusVal) || iAmWaitlisted;
  const canShowFeedback = eventEnded && (iAmAttendee || iAmWaitlisted) && !myFeedback;
  const isOrganizer = user?.id === event?.organizer_id;
  const isOrganizerOrAdmin = isOrganizer || !!isAdmin;

  const eventStatus = useMemo(() => {
    if (!startISO || !endISO) {
      return { text: 'Date TBD', color: 'bg-gray-400' };
    }
    if (eventEnded) {
      return { text: 'Past', color: 'bg-red-500' };
    }
    if (eventStarted) {
      return { text: 'Ongoing', color: 'bg-green-500' };
    }
    return { text: 'Upcoming', color: 'bg-blue-500' };
  }, [startISO, endISO, eventEnded, eventStarted]);

  const eventDateLabel = useMemo(() => {
    if (!event?.start_date) {
      return 'Date not available';
    }
    const startDateIST = utcToZonedTime(parseISO(event.start_date), istZone);
    return format(startDateIST, 'EEEE, MMMM d, yyyy');
  }, [event?.start_date, istZone]);

  const eventTimeLabel = useMemo(() => {
    if (!event?.start_date) {
      // Preserve previous behavior: "Time not available" followed by end time if present
      let label = 'Time not available';
      if (event?.end_date) {
        const endDateIST = utcToZonedTime(parseISO(event.end_date), istZone);
        label += ` - ${format(endDateIST, 'h:mm a')}`;
      }
      return label;
    }

    const startDateIST = utcToZonedTime(parseISO(event.start_date), istZone);
    let label = format(startDateIST, 'h:mm a');

    if (event?.end_date) {
      const endDateIST = utcToZonedTime(parseISO(event.end_date), istZone);
      label += ` - ${format(endDateIST, 'h:mm a')}`;
    }

    return label;
  }, [event?.start_date, event?.end_date, istZone]);

  useEffect(() => {
    setVolunteerInterest(!!myRsvp?.wants_to_volunteer);
  }, [myRsvp?.wants_to_volunteer]);

  const upsertVolunteerRecord = useCallback(
    async (status, wantsVolunteer) => {
      if (!user?.id || !event?.id) return;
      const { error } = await supabase
        .from('event_rsvps')
        .upsert(
          {
            event_id: event.id,
            user_id: user.id,
            attendance_status: status,
            wants_to_volunteer: wantsVolunteer,
          },
          { onConflict: 'event_id,user_id' }
        );
      if (error) throw error;
    },
    [event?.id, user?.id]
  );

  const handleExportVolunteers = useCallback(async () => {
    if (!event?.id) return;
    setExportingVolunteers(true);
    try {
      const { data, error } = await supabase.rpc('admin_get_event_volunteers', { p_event_id: event.id });
      if (error) throw error;
      const rows = Array.isArray(data) ? data : (data ? [data].flat() : []);
      if (!rows || rows.length === 0) {
        toast.success('No volunteers have signed up yet.');
        return;
      }
      const normalized = rows.map((row, index) => ({
        '#': index + 1,
        name: row.full_name || 'Unknown',
        email: row.email || '',
        phone: row.phone || '',
        rsvp_status: row.rsvp_status || '',
        volunteered_at: row.rsvp_created_at || '',
      }));
      downloadCSV(`event-${event.id}-volunteers.csv`, normalized);
      toast.success('Volunteer list downloaded.');
    } catch (err) {
      logger.error('Failed to export volunteers', err);
      toast.error('Failed to export volunteers');
    } finally {
      setExportingVolunteers(false);
    }
  }, [event?.id]);

  const isVirtualEvent = useMemo(() => {
    if (!event) return false;
    if (event.event_type === 'virtual' || event.event_type === 'hybrid') return true;
    if (typeof event.is_virtual === 'boolean') return event.is_virtual;
    return false;
  }, [event]);

  // Realtime subscription for RSVP changes
  useEffect(() => {
    if (!id || !user?.id) return;

    const channel = supabase
      .channel(`event_attendees:${id}:${user.id}`)
      .on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'event_attendees',
        filter: `event_id=eq.${id}`,
      }, () => {
        queryClient.invalidateQueries({ queryKey: ['myRsvp', id] });
      })
      .subscribe();

    return () => {
      try { supabase.removeChannel(channel); }
      catch (e) { logger.warn('Failed to remove channel:', e); }
    };
  }, [id, user?.id, queryClient]);

  // Hide success message if event has ended
  useEffect(() => {
    if (eventEnded) {
      setShowRsvpSuccess(false);
    }
  }, [eventEnded]);

  // Fetch attendees when component mounts or RSVP status changes
  useEffect(() => {
    const fetchAttendees = async () => {
      if (!id) return;

      try {
        const { data, error } = await supabase
          .from('event_attendees')
          .select(`
            id,
            user_id,
            attendance_status,
            is_waitlisted,
            profiles:profiles(
              id,
              full_name,
              first_name,
              last_name,
              avatar_url,
              role,
              current_position
            )
          `)
          .eq('event_id', id)
          .eq('attendance_status', 'going');

        if (error) throw error;
        let rows = data || [];
        const missing = rows.filter(r => !r.profiles && r.user_id).map(r => r.user_id);
        if (missing.length > 0) {
          const { data: profs, error: pErr } = await supabase
            .from('profiles_with_roles')
            .select('id, full_name, first_name, last_name, avatar_url, effective_role as role, current_position')
            .in('id', Array.from(new Set(missing)));
          if (!pErr && Array.isArray(profs)) {
            const pMap = new Map(profs.map(p => [p.id, p]));
            rows = rows.map(r => (r.profiles ? r : { ...r, profiles: pMap.get(r.user_id) || null }));
          }
        }
        if (!isMountedRef.current) return;
        setAttendees(rows);
      } catch (err) {
        logger.error('Error fetching attendees:', err);
        if (!isMountedRef.current) return;
        setError('Failed to load attendees');
      }
    };

    fetchAttendees();

    // Set up realtime subscription
    const channel = supabase
      .channel(`event-attendees-${id}`)
      .on('postgres_changes',
        {
          event: '*',
          schema: 'public',
          table: 'event_attendees',
          filter: `event_id=eq.${id}`
        },
        () => {
          fetchAttendees();
          refetchRsvp();
        }
      )
      .subscribe();

    return () => {
      supabase.removeChannel(channel).catch(() => {});
    };
  }, [id, refetchRsvp]);

  // Update RSVP banner based on attendance and event status
  // EVP-001: For paid events, only show "confirmed" banner when payment is confirmed/admin_verified.
  // Unpaid attendees see "Payment Required" banner instead.
  const paymentConfirmed = ['confirmed', 'admin_verified'].includes(paymentStatus);
  const isPaidAndUnpaid = isPaidEvent && !paymentConfirmed;
  useEffect(() => {
    setRsvpBanner(iAmAttendee && !eventStarted && !isPaidAndUnpaid);
  }, [iAmAttendee, eventStarted, isPaidAndUnpaid]);

  // Check capacity when event or attendee list changes
  useEffect(() => {
    const check = async () => {
      if (!event?.max_attendees || (iAmAttendee && !iAmWaitlisted)) {
        setIsAtCapacity(false);
        return;
      }
      const { count, error } = await supabase
        .from('event_attendees')
        .select('*', { count: 'exact', head: true })
        .eq('event_id', id)
        .eq('attendance_status', 'going')
        .eq('is_waitlisted', false);
      if (error) {
        logger.error('Capacity check error:', error);
        setIsAtCapacity(false);
        return;
      }
      setIsAtCapacity((count || 0) >= event.max_attendees);
    };
    check();
  }, [event?.max_attendees, attendees.length, id, iAmAttendee, iAmWaitlisted]);

  const normalizedAttendees = useMemo(() => {
    return (attendees || [])
      .filter((a) => a && (a.user_id || a.profiles))
      .map((attendee) => {
        const profile = attendee.profiles || {};
        const profileId = attendee.user_id || profile.id;
        const name =
          profile.full_name ||
          [profile.first_name, profile.last_name].filter(Boolean).join(' ') ||
          'Attendee';
        const role = '';
        const avatar = profile.avatar_url;

        return {
          id: attendee.id,
          profileId,
          name,
          role,
          avatar,
        };
      });
  }, [attendees]);

  const handleDelete = () => {
    setShowDeleteModal(true);
  };

  const confirmDelete = async () => {
    setLoading(true);
    setShowDeleteModal(false);
    const { error } = await supabase.rpc('delete_event_safe', { p_event_id: id });
    if (error) {
      logger.error('Error deleting event:', error);
      captureException(error, { component: 'EventDetail', action: 'confirmDelete' });
      const msg = String(error.message || '');
      if (!isMountedRef.current) return;
      if (msg.toLowerCase().includes('permission')) {
        setError('You do not have permission to delete this event.');
      } else {
        setError('Failed to delete event.');
      }
      setLoading(false);
    } else {
      if (!isMountedRef.current) return;
      navigate('/events');
    }
  };

  // eslint-disable-next-line no-unused-vars
  const handleAttend = async () => {
    if (!user) return setShowLoginPrompt(true);

    setRsvpLoading(true);
    try {
      const row = {
        event_id: id,
        user_id: user.id,
        attendance_status: 'going'
      };

      const { error } = await supabase
        .from('event_attendees')
        .upsert(row, { onConflict: 'event_id,user_id' });

      if (error) throw error;
      await upsertVolunteerRecord('going', volunteerInterest);

      setShowRsvpSuccess(true);
      await refetchRsvp();

      // Send RSVP confirmation email
      try {
        if (user?.email && event) {
          await confirmEventRsvp({
            attendee_email: user.email,
            attendee_name: user.full_name || user.name || user.email,
            event_title: event.title,
            event_date: new Date(event.start_date).toLocaleDateString(),
            event_time: `${new Date(event.start_date).toLocaleTimeString()} - ${new Date(event.end_date).toLocaleTimeString()}`,
            event_location: event.venue || event.location || 'TBD',
            organizer_name: organizer?.full_name || event.organizer_name || 'Organizer',
            event_id: id
          });
        }
      } catch (emailErr) {
        logger.warn('Failed to send RSVP confirmation email:', emailErr);
      }
    } catch (err) {
      logger.error('Error during RSVP:', err);
      captureException(err, { component: 'EventDetail', action: 'handleAttend' });
      const msg = String(err?.message || '');
      if (msg.toLowerCase().includes('permission denied')) {
        setError('You do not have permission to register for this event.');
      } else {
        setError('Failed to process your registration. Please try again.');
      }
    } finally {
      setRsvpLoading(false);
    }
  };

  // Capacity check helper (excludes waitlisted)
  const checkCapacity = async () => {
    if (!event?.max_attendees) return true; // no limit
    const { count, error } = await supabase
      .from('event_attendees')
      .select('*', { count: 'exact', head: true })
      .eq('event_id', id)
      .eq('attendance_status', 'going')
      .eq('is_waitlisted', false);
    if (error) {
      logger.error('Error checking capacity:', error);
      return false; // fail safe
    }
    return (count || 0) < event.max_attendees;
  };

  // Update RSVP status
  const updateRsvpStatus = async (status) => {
    if (!user) return setShowLoginPrompt(true);

    if (!isApproved && status === 'going') {
      setError('Your account is pending approval. You can browse events but cannot register until approved.');
      return;
    }

    if (status === 'going' && eventEnded) {
      setError('This event has already ended. Registration is closed.');
      return;
    }

    let willBeWaitlisted = false;
    if (status === 'going') {
      const hasCapacity = await checkCapacity();
      if (!hasCapacity) {
        if (event?.allow_waitlist) {
          willBeWaitlisted = true;
        } else {
          setError('This event is full. Registration is closed.');
          return;
        }
      }
    }

    setRsvpLoading(true);
    try {
      if (status === 'going') {
        const { error } = await supabase
          .from('event_attendees')
          .upsert(
            {
              event_id: id,
              user_id: user.id,
              attendance_status: 'going',
              is_waitlisted: willBeWaitlisted
            },
            { onConflict: 'event_id,user_id' }
          );
        if (error) throw error;
        await upsertVolunteerRecord('going', volunteerInterest);
        if (!isMountedRef.current) return;
        setShowRsvpSuccess(true);
        setRsvpBanner(true);
        if (willBeWaitlisted) {
          toast.success('You have been added to the waiting list. You will be automatically promoted if a spot opens up.');
        }
      } else {
        const { error } = await supabase
          .from('event_attendees')
          .delete()
          .eq('event_id', id)
          .eq('user_id', user.id);
        if (error) throw error;
        await upsertVolunteerRecord('not_going', false);
        setVolunteerInterest(false);
        if (!isMountedRef.current) return;
        setShowRsvpSuccess(false);
        setRsvpBanner(false);
      }
      await refetchRsvp();
    } catch (err) {
      logger.error('Error updating RSVP:', err);
      captureException(err, { component: 'EventDetail', action: 'updateRsvpStatus', extra: { status } });
      const msg = String(err?.message || '');
      if (isMountedRef.current) {
        if (msg.toLowerCase().includes('permission denied')) {
          setError('You do not have permission to change your registration for this event.');
        } else {
          setError(`Failed to ${status === 'going' ? 'register for' : 'cancel registration for'} this event.`);
        }
      }
    } finally {
      if (isMountedRef.current) {
        setRsvpLoading(false);
      }
    }
  };

  // Handle RSVP action
  const handleRsvp = (status) => {
    return () => updateRsvpStatus(status);
  };

  const handlePaymentSubmit = async (e) => {
    e.preventDefault();
    if (!user) return setShowLoginPrompt(true);
    if (!paymentReference.trim()) {
      toast.error('Please enter a payment reference number.');
      return;
    }
    setPaymentSubmitting(true);
    try {
      // EVP-010: Upload proof file to storage if provided
      let proofUploadUrl = null;
      if (proofFile) {
        setProofUploading(true);
        try {
          const { data: authData } = await supabase.auth.getUser();
          const authUserId = authData?.user?.id;
          if (!authUserId) throw new Error('Could not resolve user identity for upload.');
          const tenantId = event?.tenant_id;
          if (!tenantId) throw new Error('Could not resolve tenant for upload.');
          const ext = proofFile.name.split('.').pop()?.toLowerCase() || 'bin';
          const objectPath = buildEventImagePath(tenantId, id, `proof-${authUserId}-${Date.now()}.${ext}`);
          const { error: upErr } = await supabase.storage
            .from('event-images')
            .upload(objectPath, proofFile, {
              upsert: false,
              contentType: proofFile.type || 'application/octet-stream',
              cacheControl: '31536000',
            });
          if (upErr) throw upErr;
          const { data: pub } = supabase.storage.from('event-images').getPublicUrl(objectPath);
          proofUploadUrl = pub?.publicUrl || null;
        } catch (uploadErr) {
          logger.warn('Proof file upload failed, continuing with text reference only:', uploadErr);
          toast('Could not upload proof file. Submitting reference only.', { icon: '⚠️' });
        } finally {
          setProofUploading(false);
        }
      }
      await submitPaymentMutation.mutateAsync({
        eventId: id,
        proofReference: paymentReference.trim(),
        proofNotes: paymentNotes.trim() || null,
        proofUploadUrl,
      });
      toast.success('Payment proof submitted. Awaiting admin verification.');
      setPaymentReference('');
      setPaymentNotes('');
      setProofFile(null);
      await refetchMyPayment();
    } catch (err) {
      logger.error('Error submitting payment:', err);
      captureException(err, { component: 'EventDetail', action: 'handlePaymentSubmit' });
      const msg = String(err?.message || '');
      toast.error(msg || 'Failed to submit payment. Please try again.');
    } finally {
      setPaymentSubmitting(false);
    }
  };

  const handleMockPayment = async () => {
    if (!user) return setShowLoginPrompt(true);
    setPaymentSubmitting(true);
    try {
      await submitPaymentMutation.mutateAsync({
        eventId: id,
        proofReference: 'MOCK-PAYMENT-' + Date.now(),
        proofNotes: 'Mock payment (test environment only)',
        proofUploadUrl: null,
      });
      toast.success('Mock payment submitted. Awaiting admin verification.');
      await refetchMyPayment();
    } catch (err) {
      logger.error('Error submitting mock payment:', err);
      captureException(err, { component: 'EventDetail', action: 'handleMockPayment' });
      toast.error(err?.message || 'Failed to submit mock payment.');
    } finally {
      setPaymentSubmitting(false);
    }
  };

  const handleVolunteerChange = async (checked) => {
    if (!user) {
      setShowLoginPrompt(true);
      return;
    }
    if (!iAmAttendee && !iAmWaitlisted) {
      toast.error('Please RSVP before volunteering.');
      return;
    }
    setVolunteerSaving(true);
    try {
      await upsertVolunteerRecord('going', checked);
      await refetchRsvp();
      setVolunteerInterest(checked);
      toast.success(checked ? 'Volunteer preference saved' : 'Volunteer preference removed');
    } catch (err) {
      logger.error('Failed to update volunteer status', err);
      toast.error('Unable to update volunteer preference');
    } finally {
      setVolunteerSaving(false);
    }
  };

  // eslint-disable-next-line no-unused-vars
  const handleFeedbackSubmit = async (e) => {
    e.preventDefault();
    if (!user) return setShowLoginPrompt(true);

    // Don't submit if no rating is provided
    if (!feedbackRating) {
      setError('Please provide a rating before submitting feedback.');
      return;
    }

    setRsvpLoading(true);
    try {
      const payload = {
        event_id: id,
        user_id: user.id,
        rating: Math.round(Number(feedbackRating)),
        comments: feedbackComment,
      };

      // Upsert fallback when unique constraint may be missing on (event_id,user_id)
      const { data: existing, error: selErr } = await supabase
        .from('event_feedback')
        .select('id')
        .eq('event_id', id)
        .eq('user_id', user.id)
        .maybeSingle();
      if (selErr) throw selErr;
      if (existing?.id) {
        const { error: updErr } = await supabase
          .from('event_feedback')
          .update({ rating: payload.rating, comments: payload.comments })
          .eq('id', existing.id);
        if (updErr) throw updErr;
      } else {
        const { error: insErr } = await supabase
          .from('event_feedback')
          .insert(payload);
        if (insErr) throw insErr;
      }

      // Reset form and show success state
      if (!isMountedRef.current) return;
      setFeedbackSubmitted(true);
      setFeedbackRating(0);
      setFeedbackComment('');

      // Refresh feedback data
      await refetchFeedback();

      // Send feedback notification to organizer
      try {
        if (event?.organizer_email || organizer?.email) {
          await notifyEventFeedbackSubmitted({
            organizer_email: event?.organizer_email || organizer?.email,
            organizer_name: organizer?.full_name || event?.organizer_name || 'Organizer',
            attendee_name: user.full_name || user.name || user.email,
            event_title: event.title,
            rating: feedbackRating,
            comments: feedbackComment,
            event_id: id
          });
        }
      } catch (emailErr) {
        logger.warn('Failed to send feedback notification email:', emailErr);
      }

    } catch (err) {
      logger.error('Error submitting feedback:', err?.message || err, err);
      const msg = String(err?.message || '');
      if (isMountedRef.current) {
        if (msg.toLowerCase().includes('permission denied')) {
          setError('You do not have permission to submit feedback for this event.');
        } else {
          setError('Failed to submit your feedback. Please try again.');
        }
      }
    } finally {
      if (isMountedRef.current) {
        setRsvpLoading(false);
      }
    }
  };

  // eslint-disable-next-line no-unused-vars
  const submitFeedback = async ({ rating, comment }) => {
    if (!user) return setShowLoginPrompt(true);

    setRsvpLoading(true);
    try {
      const payload = {
        event_id: id,
        user_id: user.id,
        rating: Math.round(Number(rating)),
        comments: comment,
      };

      const { data: existing2, error: selErr2 } = await supabase
        .from('event_feedback')
        .select('id')
        .eq('event_id', id)
        .eq('user_id', user.id)
        .maybeSingle();
      if (selErr2) throw selErr2;
      if (existing2?.id) {
        const { error: updErr2 } = await supabase
          .from('event_feedback')
          .update({ rating: payload.rating, comments: payload.comments })
          .eq('id', existing2.id);
        if (updErr2) throw updErr2;
      } else {
        const { error: insErr2 } = await supabase
          .from('event_feedback')
          .insert(payload);
        if (insErr2) throw insErr2;
      }

      if (!isMountedRef.current) return;
      setFeedbackSubmitted(true);
      await refetchFeedback();
    } catch (err) {
      logger.error('Error submitting feedback:', err);
      const msg = String(err?.message || '');
      if (isMountedRef.current) {
        if (msg.toLowerCase().includes('permission denied')) {
          setError('You do not have permission to submit feedback for this event.');
        } else {
          setError('Failed to submit your feedback. Please try again.');
        }
      }
    } finally {
      if (isMountedRef.current) {
        setRsvpLoading(false);
      }
    }
  };

  if (isLoading) {
    return (
      <div className="min-h-screen flex items-center justify-center">
        <div className="animate-spin rounded-full h-12 w-12 border-t-2 border-b-2 border-blue-500"></div>
      </div>
    );
  }

  if (showLoginPrompt) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-gray-50">
        <div className="bg-white p-8 rounded-lg shadow-md max-w-md w-full text-center">
          <div className="mx-auto flex items-center justify-center h-12 w-12 rounded-full bg-blue-100">
            <svg className="h-6 w-6 text-blue-600" fill="none" viewBox="0 0 24 24" stroke="currentColor">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M12 15v2m-6 4h12a2 2 0 002-2v-6a2 2 0 00-2-2H6a2 2 0 00-2 2v6a2 2 0 002 2zm10-10V7a4 4 0 00-8 0v4h8z" />
            </svg>
          </div>
          <h2 className="mt-3 text-xl font-medium text-gray-900">Authentication Required</h2>
          <p className="mt-2 text-gray-600">You need to be logged in to view this event.</p>
          <div className="mt-6">
            <Link
              to="/login"
              state={{ from: window.location.pathname }}
              className="w-full flex justify-center py-2 px-4 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500"
            >
              Log in
            </Link>
            <p className="mt-3 text-sm text-gray-500">
              Don't have an account?{' '}
              <Link to="/register" className="font-medium text-blue-600 hover:text-blue-500">
                Sign up
              </Link>
            </p>
          </div>
        </div>
      </div>
    );
  }

  if (error) return <div className="text-center p-4 text-red-500 bg-red-100 rounded-md">Error: {error}</div>;
  if (!event) return <div className="text-center p-4">Event not found.</div>;

  const canViewFeedback = eventEnded || event.status === 'completed' || !!isAdmin;
  const shareUrl = typeof window !== 'undefined' ? window.location.href : '';
  const shareTitle = event.title || '';

  // Tab list — computed inline (not a hook) since it depends on post-load values
  const tabs = [
    { id: 'overview', label: 'Overview' },
    { id: 'attendees', label: `Attendees (${attendees.length})` },
  ];
  // Feedback tab: visible to attendees (submit) or organizers/admins (view dashboard)
  if (canShowFeedback || canViewFeedback || isOrganizerOrAdmin) {
    tabs.push({ id: 'feedback', label: 'Feedback' });
  }
  // Manage tab: organizer or admin only
  if (isOrganizerOrAdmin) {
    tabs.push({ id: 'manage', label: 'Manage' });
  }

  return (
    <div className="bg-gray-50">
      <div className="container mx-auto p-4 md:p-6">
        <Link to="/events" className="flex items-center text-sm font-medium text-gray-600 hover:text-gray-900 mb-4">
          <ArrowLeft className="w-4 h-4 mr-2" />
          Back to All Events
        </Link>

        <div className="bg-white rounded-lg shadow-lg overflow-hidden">
          <button
            type="button"
            className="w-full h-48 md:h-64 cursor-zoom-in focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500"
            onClick={() => event.featured_image_url && setShowImageModal(true)}
          >
            <ImageWithFallback
              src={event.featured_image_url}
              alt={event.title}
              className="w-full h-full object-cover"
              placeholderSrc="/event-placeholder.svg"
              emptyMessage="Event image to be uploaded"
            />
          </button>
          <div className="p-6">
            <div className="flex flex-col sm:flex-row justify-between items-start mb-2">
              <div>
                <h1 className="text-3xl md:text-4xl font-bold text-gray-800 mb-2 sm:mb-0">{event.title}</h1>
                <p className="text-lg text-gray-500 mt-1">{event.short_description}</p>
                {event.organizer_name && <p className="text-md text-gray-600 mt-2">by {event.organizer_name}</p>}
              </div>
              <span className={`px-3 py-1 text-sm font-semibold text-white rounded-full ${eventStatus.color} flex-shrink-0 mt-2 sm:mt-0`}>
                {eventStatus.text}
              </span>
            </div>
            {isPaidEvent && (
              <div className="mt-2 flex items-center gap-2">
                <span className="px-2 py-0.5 text-xs font-semibold bg-amber-100 text-amber-800 rounded-full">
                  Paid Event
                </span>
                {paymentInfo?.amount && (
                  <span className="text-sm text-gray-700 font-medium">
                    {paymentInfo.currency === 'INR' ? '₹' : paymentInfo.currency} {paymentInfo.amount}
                  </span>
                )}
              </div>
            )}

            <div className="mt-4">
              <SocialShareButtons url={shareUrl} title={shareTitle} />
            </div>

            {/* ─── Event Workspace Tabs ─── */}
            <div className="mt-6 border-b border-gray-200" role="tablist" aria-label="Event workspace">
              <nav className="flex gap-1 -mb-px overflow-x-auto" aria-label="Event tabs">
                {tabs.map((tab) => (
                  <button
                    key={tab.id}
                    role="tab"
                    aria-selected={activeTab === tab.id}
                    aria-controls={`panel-${tab.id}`}
                    onClick={() => setTab(tab.id)}
                    className={`whitespace-nowrap px-4 py-2.5 text-sm font-medium border-b-2 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2 ${
                      activeTab === tab.id
                        ? 'border-ocean-500 text-ocean-600'
                        : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
                    }`}
                  >
                    {tab.label}
                  </button>
                ))}
              </nav>
            </div>

            {/* ─── Overview Tab ─── */}
            {activeTab === 'overview' && (
            <div className="grid grid-cols-1 md:grid-cols-3 gap-6 mt-6">
              {/* Event Info */}
              <div className="md:col-span-2 space-y-4">
                <p className="text-gray-600 whitespace-pre-wrap">{event.description}</p>
                <div className="flex items-center text-gray-600 mb-2">
                  <Calendar className="w-5 h-5 mr-3 text-blue-500"/>
                  <span>
                    {eventDateLabel}
                  </span>
                </div>
                <div className="flex items-center text-gray-600 mb-2">
                  <Clock className="w-5 h-5 mr-3 text-blue-500"/>
                  <span>
                    {eventTimeLabel}
                  </span>
                </div>

                {isVirtualEvent && event.virtual_link ? (() => {
                  const safeLink = sanitizeUrl(event.virtual_link);
                  return safeLink.valid && safeLink.url && (
                  <div className="flex items-center text-gray-600 mb-2">
                    <MapPin className="w-5 h-5 mr-3 text-green-500"/>
                    <a
                      href={safeLink.url}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="text-blue-600 hover:underline"
                    >
                      Join Virtual Event
                    </a>
                  </div>
                  );
                })() : ((event.venue || event.address) && (
                  <div className="flex items-start text-gray-600 mb-2">
                    <MapPin className="w-5 h-5 mr-3 text-red-500 mt-0.5"/>
                    <div>
                      {event.venue && <div className="mb-1">{event.venue}</div>}
                      {event.address && <div className="text-sm text-gray-700">{event.address}</div>}
                    </div>
                  </div>
                ))}

                {event.category && <div className="flex items-center text-gray-600 mb-2"><BarChart2 className="w-5 h-5 mr-3 text-purple-500"/><span>Category: {event.category}</span></div>}

                {event.tags && event.tags.length > 0 && (
                  <div className="flex items-center text-gray-600 flex-wrap gap-1.5">
                    <Tag className="w-4 h-4 mr-1 text-gray-400 shrink-0"/>
                    {event.tags.map(tag => (
                      <Link
                        to={`/events?tag=${encodeURIComponent(tag)}`}
                        key={tag}
                        className="inline-flex items-center bg-slate-50 text-slate-600 text-[11px] font-medium px-2 py-0.5 rounded-md border border-slate-200 hover:bg-ocean-50 hover:text-ocean-600 hover:border-ocean-200 cursor-pointer transition-all duration-200"
                      >
                        {tag}
                      </Link>
                    ))}
                  </div>
                )}

                {event.sponsor_info && (
                  <div className="bg-gray-50 border rounded-lg p-4 text-gray-700">
                    <h3 className="text-base font-semibold text-gray-900 mb-2">Sponsors &amp; Partners</h3>
                    <p className="text-sm whitespace-pre-line break-words">
                      {event.sponsor_info}
                    </p>
                  </div>
                )}
              </div>

              {/* RSVP & Admin */}
              <div className="md:col-span-1 space-y-4">
                {(organizer || event.organizer_name || event.organizer_email || event.organizer_phone) && (
                  <div className="bg-gray-50 p-4 rounded-lg border">
                    <h3 className="font-bold text-lg mb-3">Organizer</h3>
                    <div className="flex items-center gap-3">
                      <img
                        src={(organizer?.avatar_url) || '/default-avatar.svg'}
                        alt={(organizer?.name) || 'Organizer'}
                        className="w-10 h-10 rounded-full"
                        onError={(e) => {
                          e.target.onerror = null;
                          e.target.src = '/default-avatar.svg';
                        }}
                      />
                      <div>
                        {(organizer?.name || event.organizer_name) && <div className="font-medium text-gray-800">{organizer?.name || event.organizer_name}</div>}
                        {organizer?.company_name && <div className="text-sm text-gray-500">{organizer.company_name}</div>}
                        {organizer?.current_location && <div className="text-sm text-gray-500">{organizer.current_location}</div>}
                        {organizer?.graduation_year && <div className="text-xs text-gray-400">Batch of {organizer.graduation_year}</div>}
                      </div>
                    </div>
                    {(isOrganizerOrAdmin) && (
                      <div className="mt-3 space-y-1">
                        {(organizer?.email || event.organizer_email) && <a className="text-sm text-blue-600 hover:underline" href={`mailto:${organizer?.email || event.organizer_email}`}>{organizer?.email || event.organizer_email}</a>}
                        {(organizer?.phone || event.organizer_phone) && <a className="block text-sm text-blue-600 hover:underline" href={`tel:${organizer?.phone || event.organizer_phone}`}>{organizer?.phone || event.organizer_phone}</a>}
                      </div>
                    )}
                  </div>
                )}

                <div className="bg-gray-50 p-4 rounded-lg border">
                  <h3 className="font-bold text-lg mb-3 text-center">Register for this event</h3>
                  {event?.max_attendees > 0 && (
                    <div className="text-center text-sm text-gray-600 mb-2">
                      Capacity: {attendees.filter(a => !a.is_waitlisted).length} / {event.max_attendees} confirmed
                      {attendees.filter(a => a.is_waitlisted).length > 0 && (
                        <span className="block text-xs text-gray-500">
                          {attendees.filter(a => a.is_waitlisted).length} on waitlist
                        </span>
                      )}
                    </div>
                  )}
                  {error && <div className="text-center p-2 mb-3 bg-red-100 text-red-700 rounded">{error}</div>}
                  {rsvpBanner && !iAmWaitlisted && (
                    <div className="mb-3 rounded-md border p-3 bg-blue-50 text-blue-800 text-center">
                    Your attendance is confirmed!
                    </div>
                  )}
                  {iAmAttendee && !iAmWaitlisted && isPaidAndUnpaid && !eventEnded && (
                    <div className="mb-3 rounded-md border p-3 bg-amber-50 text-amber-800 text-center">
                      <p className="font-semibold">Payment Required to Confirm Your Spot</p>
                      <p className="text-sm mt-1">You're registered, but your spot is not confirmed until payment is verified. Complete payment below.</p>
                    </div>
                  )}
                  {eventEnded ? (
                    <div className="text-center text-gray-500">Event ended</div>
                  ) : iAmWaitlisted && !eventStarted ? (
                    <div className="text-center">
                      <div className="flex items-center justify-center text-amber-600 font-semibold mb-2">
                        <Clock className="w-5 h-5 mr-2"/> You are on the waitlist
                      </div>
                      <p className="text-sm text-gray-600 mb-2">
                        You will be automatically promoted if a spot opens up.
                      </p>
                      <button
                        data-testid="event-cancel-rsvp-button"
                        onClick={handleRsvp('not_going')}
                        disabled={rsvpLoading}
                        className="text-sm text-red-500 hover:underline"
                      >
                        Cancel registration
                      </button>
                    </div>
                  ) : iAmAttendee && !eventStarted ? (
                    <div className="text-center">
                      <div className="flex items-center justify-center text-green-600 font-semibold mb-2">
                        <CheckCircle className="w-5 h-5 mr-2"/> You are going!
                      </div>
                      <button
                        data-testid="event-cancel-rsvp-button"
                        onClick={handleRsvp('not_going')}
                        disabled={rsvpLoading}
                        className="text-sm text-red-500 hover:underline"
                      >
                        Cancel registration
                      </button>
                    </div>
                  ) : (
                    <button
                      data-testid="event-rsvp-button"
                      onClick={handleRsvp('going')}
                      disabled={rsvpLoading || eventStarted || (isAtCapacity && !event?.allow_waitlist)}
                      className="inline-flex items-center justify-center w-full min-h-[44px] px-4 rounded-lg bg-gradient-to-b from-ocean-500 to-ocean-600 text-white font-bold hover:from-ocean-600 hover:to-ocean-700 transition-[colors,opacity,transform,shadow] duration-200 ease-out focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2 disabled:bg-gray-400 disabled:opacity-50 disabled:cursor-not-allowed"
                    >
                      {rsvpLoading ? 'Processing...' : (isAtCapacity && event?.allow_waitlist) ? 'Join Waiting List' : isAtCapacity ? 'Event Full' : 'Attend Event'}
                    </button>
                  )}
                  <div className="mt-4 pt-4 border-t text-left">
                    <label className="flex items-start gap-3">
                      <input
                        type="checkbox"
                        data-testid="event-volunteer-checkbox"
                        className="mt-1 h-4 w-4 text-ocean-600 border-gray-300 rounded focus:ring-ocean-500"
                        checked={volunteerInterest}
                        onChange={(e) => handleVolunteerChange(e.target.checked)}
                        disabled={volunteerSaving || rsvpLoading || showLoginPrompt || !isApproved}
                      />
                      <div>
                        <p className="text-sm font-medium text-gray-900">Volunteer to help at this event</p>
                        <p className="text-xs text-gray-500">
                          We’ll share your name, email, and phone with the organizer so they can coordinate tasks.
                        </p>
                      </div>
                    </label>
                    {volunteerInterest && (
                      <p className="mt-2 text-sm text-green-600">
                        You have volunteered for this event.
                      </p>
                    )}
                  </div>
                  {canShowFeedback && !feedbackSubmitted && (
                    <div className="mt-4 pt-4 border-t">
                      <h4 className="font-bold text-md mb-2 text-center">How was your experience?</h4>
                      <Link
                        to={`/events/${id}/feedback`}
                        className="flex items-center justify-center w-full min-h-[44px] px-4 rounded-lg bg-gradient-to-b from-ocean-500 to-ocean-600 text-white font-bold hover:from-ocean-600 hover:to-ocean-700 transition-[colors,opacity,transform,shadow] duration-200 ease-out focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
                      >
                        <Star className="w-4 h-4 mr-2" /> Give Detailed Feedback
                      </Link>
                      <p className="text-xs text-gray-500 text-center mt-2">Share your experience to help us improve future events</p>
                    </div>
                  )}
                  {(feedbackSubmitted || myFeedback) && (
                    <div className="mt-4 pt-4 border-t">
                      <div className="text-center text-green-600 font-semibold mb-2">
                        Thank you for your feedback!
                      </div>
                      <Link
                        to={`/events/${id}/feedback`}
                        className="text-sm text-ocean-600 hover:underline block text-center"
                      >
                        View your feedback
                      </Link>
                    </div>
                  )}
                </div>

                {/* Payment Section for Paid Events */}
                {isPaidEvent && user && !hasHubItem && (
                  <div className="bg-gray-50 p-4 rounded-lg border">
                    <h3 className="font-bold text-lg mb-3 text-center">Payment</h3>

                    {/* Payment Status Badge */}
                    {myPaymentRecord && (
                      <div className={`mb-3 rounded-md border p-2 text-center text-sm font-medium ${paymentStatusColors[paymentStatus] || 'bg-gray-100 text-gray-800'}`}>
                        {paymentStatusLabels[paymentStatus] || paymentStatus}
                      </div>
                    )}

                    {/* Payment instructions + form */}
                    {(!myPaymentRecord || ['pending_payment', 'payment_submitted', 'failed'].includes(paymentStatus)) && !eventEnded && (
                      <div className="space-y-3">
                        {paymentInfo?.manual_instructions && (
                          <div className="bg-white p-3 rounded border text-sm text-gray-700">
                            <p className="font-medium text-gray-900 mb-1">How to pay:</p>
                            <p className="whitespace-pre-wrap">{paymentInfo.manual_instructions}</p>
                          </div>
                        )}

                        {paymentInfo?.amount && (
                          <div className="text-center">
                            <p className="text-sm text-gray-600">Amount to pay:</p>
                            <p className="text-xl font-bold text-gray-900">
                              {formatCurrency(paymentInfo.amount, paymentInfo.currency)}
                            </p>
                          </div>
                        )}

                        <form onSubmit={handlePaymentSubmit} className="space-y-2">
                          <div>
                            <label className="block text-sm font-medium text-gray-700 mb-1">
                              {paymentInfo?.reference_label || 'Transaction Reference / UTR'} *
                            </label>
                            <input
                              type="text"
                              value={paymentReference}
                              onChange={(e) => setPaymentReference(e.target.value)}
                              className="form-input w-full px-3 py-2 rounded-lg text-sm"
                              placeholder="Enter reference number"
                              disabled={paymentSubmitting}
                            />
                          </div>
                          <div>
                            <label className="block text-sm font-medium text-gray-700 mb-1">
                              Notes (optional)
                            </label>
                            <textarea
                              value={paymentNotes}
                              onChange={(e) => setPaymentNotes(e.target.value)}
                              rows={2}
                              className="form-input w-full px-3 py-2 rounded-lg text-sm"
                              placeholder="Any additional notes..."
                              disabled={paymentSubmitting}
                            />
                          </div>
                          {/* EVP-010: Proof file upload */}
                          <div>
                            <label className="block text-sm font-medium text-gray-700 mb-1">
                              Payment Screenshot (optional)
                            </label>
                            <input
                              type="file"
                              accept="image/jpeg,image/png,image/webp,image/gif,application/pdf"
                              onChange={handleProofFileChange}
                              className="block w-full text-sm text-gray-500 file:mr-3 file:py-1.5 file:px-3 file:rounded-lg file:border-0 file:text-sm file:font-medium file:bg-ocean-50 file:text-ocean-700 hover:file:bg-ocean-100"
                              disabled={paymentSubmitting || proofUploading}
                            />
                            {proofFile && (
                              <p className="text-xs text-gray-500 mt-1">Selected: {proofFile.name}</p>
                            )}
                          </div>
                          <button
                            type="submit"
                            disabled={paymentSubmitting}
                            className="inline-flex items-center justify-center w-full min-h-[40px] px-3 rounded-lg bg-gradient-to-b from-ocean-500 to-ocean-600 text-white font-bold text-sm hover:from-ocean-600 hover:to-ocean-700 transition disabled:bg-gray-400 disabled:opacity-50"
                          >
                            {paymentSubmitting ? 'Submitting...' : 'Submit Payment Proof'}
                          </button>
                        </form>

                        {/* Mock Payment Button (non-production only) */}
                        {paymentInfo?.payment_mode === 'mock' && mockPaymentsEnabled && process.env.NODE_ENV !== 'production' && (
                          <button
                            type="button"
                            onClick={handleMockPayment}
                            disabled={paymentSubmitting}
                            className="inline-flex items-center justify-center w-full min-h-[40px] px-3 rounded-lg bg-purple-100 text-purple-800 font-bold text-sm hover:bg-purple-200 transition disabled:bg-gray-100 disabled:opacity-50"
                          >
                            {paymentSubmitting ? 'Processing...' : 'Mock Payment (Test Only)'}
                          </button>
                        )}
                      </div>
                    )}

                    {/* Confirmed / verified state */}
                    {['admin_verified', 'confirmed'].includes(paymentStatus) && (
                      <div className="bg-white p-3 rounded border text-sm space-y-1">
                        <div className="flex items-center justify-between">
                          <p className="font-medium text-gray-900">Payment Receipt</p>
                          <button
                            type="button"
                            onClick={() => downloadReceipt(event, paymentInfo, myPaymentRecord, paymentStatus)}
                            className="text-xs text-ocean-600 hover:text-ocean-700 font-medium hover:underline"
                          >
                            Download Receipt
                          </button>
                        </div>
                        <p><span className="text-gray-500">Event:</span> {event.title}</p>
                        <p><span className="text-gray-500">Amount:</span> {formatCurrency(paymentInfo?.amount, paymentInfo?.currency)}</p>
                        <p><span className="text-gray-500">Status:</span> {paymentStatusLabels[paymentStatus]}</p>
                        {myPaymentRecord?.proof_reference && (
                          <p><span className="text-gray-500">Reference:</span> {myPaymentRecord.proof_reference}</p>
                        )}
                        {myPaymentRecord?.created_at && (
                          <p><span className="text-gray-500">Submitted:</span> {new Date(myPaymentRecord.created_at).toLocaleDateString()}</p>
                        )}
                        {myPaymentRecord?.verified_at && (
                          <p><span className="text-gray-500">Verified:</span> {new Date(myPaymentRecord.verified_at).toLocaleDateString()}</p>
                        )}
                      </div>
                    )}

                    {/* Cancelled / refunded state */}
                    {['cancelled', 'refunded'].includes(paymentStatus) && (
                      <div className="text-center text-sm text-gray-600">
                        <p>{paymentStatusLabels[paymentStatus]}</p>
                        {myPaymentRecord?.verification_notes && (
                          <p className="mt-1 text-gray-500">{myPaymentRecord.verification_notes}</p>
                        )}
                      </div>
                    )}
                  </div>
                )}

                {/* P0I: Alumni Giving redirect for paid events with hub item */}
                {hasHubItem && (
                  <div className="bg-blue-50 border border-blue-200 rounded-lg p-4 mb-4">
                    <p className="text-sm text-blue-800 font-medium">
                      Event contributions are now managed via Contributions.
                    </p>
                    <p className="text-xs text-blue-600 mt-1">
                      Please use the Alumni Giving links below to contribute. Legacy payment records remain available for reference.
                    </p>
                  </div>
                )}

                {/* P0B: Alumni Giving Hub contextual widget */}
                <LinkedGivingWidget entityType="event" entityId={id} compact />

                {isOrganizerOrAdmin && (
                  <div className="bg-white p-4 rounded-xl border border-gray-200 shadow-sm">
                    <h3 className="text-sm font-semibold text-gray-700 mb-3 uppercase tracking-wide">{isAdmin ? 'Admin Tools' : 'Organizer Tools'}</h3>
                    <button
                      type="button"
                      onClick={() => setTab('manage')}
                      className="inline-flex items-center gap-2 w-full text-sm font-medium text-ocean-600 px-3 py-2 rounded-lg hover:bg-ocean-50 transition-colors"
                    >
                      <Edit className="w-4 h-4 text-ocean-500"/> Go to Manage tab
                    </button>
                  </div>
                )}
              </div>
            </div>
            )} {/* end Overview tab */}

            {/* ─── Attendees Tab ─── */}
            {activeTab === 'attendees' && (
              <div id="panel-attendees" role="tabpanel" className="mt-6">
                <div className="flex items-center justify-between mb-4">
                  <h3 className="text-2xl font-bold text-gray-800 flex items-center"><Users className="w-6 h-6 mr-3"/>Attendees ({attendees.length})</h3>
                </div>
                {attendees.length > 0 ? (
                  <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-4">
                    {normalizedAttendees.map((attendee) => (
                      <Link
                        to={attendee.profileId ? `/profile/${attendee.profileId}` : '#'}
                        key={attendee.id}
                        className="flex items-center gap-3 p-3 rounded-lg border border-gray-100 hover:bg-gray-50 transition-colors"
                      >
                        <div className="w-12 h-12 rounded-full overflow-hidden bg-gray-100 shrink-0">
                          <ImageWithFallback
                            src={attendee.avatar}
                            alt={attendee.name}
                            className="w-12 h-12"
                            placeholderSrc="/default-avatar.svg"
                            emptyMessage="Profile image to be uploaded"
                          />
                        </div>
                        <div className="min-w-0">
                          <p className="font-semibold text-sm text-gray-800 truncate">{attendee.name}</p>
                          {attendee.role && <p className="text-xs text-gray-500">{attendee.role}</p>}
                        </div>
                      </Link>
                    ))}
                  </div>
                ) : (
                  <div className="text-center py-12">
                    <Users className="w-12 h-12 text-gray-400 mx-auto mb-3" />
                    <p className="text-gray-500 font-medium">No attendees yet</p>
                    <p className="text-gray-400 text-sm mt-1">Be the first to register for this event!</p>
                  </div>
                )}
              </div>
            )}

            {/* ─── Feedback Tab ─── */}
            {activeTab === 'feedback' && (
              <div id="panel-feedback" role="tabpanel" className="mt-6">
                <h3 className="text-2xl font-bold text-gray-800 mb-4 flex items-center"><BarChart2 className="w-6 h-6 mr-3"/>Feedback</h3>
                {/* Organizer/Admin: link to feedback dashboard */}
                {isOrganizerOrAdmin && canViewFeedback && (
                  <div className="mb-6">
                    <Link
                      to={isAdmin ? `/admin/events/${id}/feedback` : `/events/${id}/feedback-dashboard`}
                      className="inline-flex items-center gap-2 text-sm font-medium text-ocean-600 hover:text-ocean-800"
                    >
                      <BarChart2 className="w-4 h-4"/> Open feedback dashboard
                    </Link>
                  </div>
                )}
                {/* Attendee: inline feedback form */}
                {canShowFeedback ? (
                  <div className="bg-white rounded-lg border p-6">
                    <p className="text-gray-600 mb-4">Share your feedback to help us improve future events.</p>
                    <div className="space-y-4">
                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-1">Rating</label>
                        <div className="flex gap-1">
                          {[1, 2, 3, 4, 5].map((star) => (
                            <button
                              key={star}
                              type="button"
                              onClick={() => setFeedbackRating(star)}
                              className="p-1 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 rounded"
                              aria-label={`${star} star${star > 1 ? 's' : ''}`}
                            >
                              <Star className={`w-6 h-6 ${feedbackRating >= star ? 'text-amber-400 fill-amber-400' : 'text-gray-300'}`} />
                            </button>
                          ))}
                        </div>
                      </div>
                      <div>
                        <label className="block text-sm font-medium text-gray-700 mb-1">Comment (optional)</label>
                        <textarea
                          value={feedbackComment}
                          onChange={(e) => setFeedbackComment(e.target.value)}
                          rows={4}
                          className="form-input w-full px-3 py-2 rounded-lg text-sm"
                          placeholder="Tell us about your experience..."
                        />
                      </div>
                      {error && <div className="text-sm text-red-600 bg-red-50 rounded p-2">{error}</div>}
                      {feedbackSubmitted && (
                        <div className="text-sm text-green-700 bg-green-50 rounded p-3">
                          Thank you! Your feedback has been submitted.
                        </div>
                      )}
                      <button
                        type="button"
                        onClick={handleFeedbackSubmit}
                        disabled={rsvpLoading || feedbackRating === 0}
                        className="inline-flex items-center justify-center px-4 py-2 rounded-lg bg-gradient-to-b from-ocean-500 to-ocean-600 text-white font-bold text-sm hover:from-ocean-600 hover:to-ocean-700 transition disabled:bg-gray-400 disabled:opacity-50"
                      >
                        {rsvpLoading ? 'Submitting...' : 'Submit Feedback'}
                      </button>
                    </div>
                  </div>
                ) : myFeedback ? (
                  <div className="bg-white rounded-lg border p-6">
                    <div className="flex items-center gap-2 mb-2">
                      <Star className="w-5 h-5 text-amber-400 fill-amber-400" />
                      <span className="font-medium text-gray-900">Your rating: {myFeedback.rating}/5</span>
                    </div>
                    {myFeedback.comments && <p className="text-gray-600 text-sm">{myFeedback.comments}</p>}
                    <p className="text-xs text-gray-400 mt-2">You have already submitted feedback for this event.</p>
                  </div>
                ) : !eventEnded ? (
                  <div className="bg-blue-50 border border-blue-200 rounded-lg p-6 text-center">
                    <p className="text-blue-800 font-medium">Feedback Not Yet Available</p>
                    <p className="text-blue-600 text-sm mt-1">Feedback can only be submitted after the event has ended.</p>
                  </div>
                ) : !iAmAttendee ? (
                  <div className="bg-yellow-50 border border-yellow-200 rounded-lg p-6 text-center">
                    <p className="text-yellow-800 font-medium">Feedback Restricted</p>
                    <p className="text-yellow-600 text-sm mt-1">Only attendees who registered for this event can submit feedback.</p>
                  </div>
                ) : (
                  <div className="bg-gray-50 border rounded-lg p-6 text-center">
                    <p className="text-gray-600">Feedback loading...</p>
                  </div>
                )}
              </div>
            )}

            {/* ─── Manage Tab (organizer/admin only) ─── */}
            {activeTab === 'manage' && isOrganizerOrAdmin && (
              <div id="panel-manage" role="tabpanel" className="mt-6">
                <h3 className="text-2xl font-bold text-gray-800 mb-4">{isAdmin ? 'Admin Actions' : 'Organizer Actions'}</h3>
                <div className="bg-white rounded-lg border p-6">
                  <div className="flex flex-col gap-2 max-w-md">
                    <Link
                      to={`/events/edit/${id}`}
                      className="inline-flex items-center gap-2 w-full text-sm font-medium text-gray-700 px-3 py-2.5 rounded-lg hover:bg-gray-50 transition-colors border border-gray-200"
                    >
                      <Edit className="w-4 h-4 text-amber-500"/> Edit event details
                    </Link>
                    <button
                      onClick={handleDelete}
                      disabled={loading}
                      className="inline-flex items-center gap-2 w-full text-sm font-medium text-gray-700 px-3 py-2.5 rounded-lg hover:bg-red-50 hover:text-red-600 transition-colors border border-gray-200 disabled:opacity-40"
                    >
                      <Trash2 className="w-4 h-4 text-red-500"/> {loading ? 'Deleting...' : 'Delete event'}
                    </button>
                    <button
                      type="button"
                      onClick={handleExportVolunteers}
                      disabled={exportingVolunteers}
                      className="inline-flex items-center gap-2 w-full text-sm font-medium text-gray-700 px-3 py-2.5 rounded-lg hover:bg-indigo-50 hover:text-indigo-600 transition-colors border border-gray-200 disabled:opacity-40"
                    >
                      <Users className="w-4 h-4 text-indigo-500"/> {exportingVolunteers ? 'Exporting…' : 'Export volunteers'}
                    </button>
                    {canViewFeedback && (
                      <Link
                        to={isAdmin ? `/admin/events/${id}/feedback` : `/events/${id}/feedback-dashboard`}
                        className="inline-flex items-center gap-2 w-full text-sm font-medium text-gray-700 px-3 py-2.5 rounded-lg hover:bg-ocean-50 hover:text-ocean-600 transition-colors border border-gray-200"
                      >
                        <BarChart2 className="w-4 h-4 text-ocean-500"/> View feedback dashboard
                      </Link>
                    )}
                  </div>
                </div>

                {/* TS-EVT-08: Event Groups Linker */}
                <div className="mt-6">
                  <EventGroupsLinker eventId={id} />
                </div>
              </div>
            )}

            {/* Image Modal */}
            {showImageModal && (
              <div
                ref={imageModalRef}
                role="dialog"
                aria-modal="true"
                aria-label="Full size event image"
                className="fixed inset-0 z-[var(--fc-layer-modal-content)] flex items-center justify-center"
              >
                <div
                  className="absolute inset-0 bg-black bg-opacity-70"
                  onClick={() => setShowImageModal(false)}
                />
                <div className="relative max-w-5xl max-h-[90vh] mx-4 flex flex-col">
                  <button
                    type="button"
                    onClick={() => setShowImageModal(false)}
                    className="self-end mb-2 text-white/80 hover:text-white focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white rounded-full"
                    aria-label="Close image preview"
                  >
                    ✕
                  </button>
                  <div className="bg-black rounded-lg overflow-hidden shadow-2xl flex-1 flex items-center justify-center">
                    <img
                      src={event.featured_image_url}
                      alt={event.title}
                      className="max-h-[80vh] w-auto object-contain"
                    />
                  </div>
                </div>
              </div>
            )}

            {/* Delete Confirmation Modal */}
            {showDeleteModal && (
              <div ref={deleteModalRef} role="dialog" aria-modal="true" aria-labelledby="delete-modal-title" className="fixed inset-0 z-[var(--fc-layer-modal-content)] flex items-center justify-center">
                <div className="absolute inset-0 bg-black bg-opacity-50" onClick={() => setShowDeleteModal(false)} />
                <div className="relative bg-white rounded-lg shadow-xl max-w-md w-full mx-4 p-6">
                  <h3 id="delete-modal-title" className="text-lg font-bold text-gray-900 mb-2">Delete Event</h3>
                  <p className="text-gray-600 mb-4">
                    Are you sure you want to delete <strong>{event.title}</strong>? This action cannot be undone.
                  </p>
                  <div className="flex justify-end gap-3">
                    <button
                      onClick={() => setShowDeleteModal(false)}
                      className="px-4 py-2 text-sm font-medium text-gray-700 bg-gray-100 rounded-lg hover:bg-gray-200"
                    >
                      Cancel
                    </button>
                    <button
                      onClick={confirmDelete}
                      disabled={loading}
                      className="px-4 py-2 text-sm font-medium text-white bg-red-600 rounded-lg hover:bg-red-700 disabled:opacity-50"
                    >
                      {loading ? 'Deleting...' : 'Delete'}
                    </button>
                  </div>
                </div>
              </div>
            )}

            {/* Attendees Modal */}
            {attendeesOpen && (
              <div ref={attendeesModalRef} role="dialog" aria-modal="true" aria-labelledby="attendees-title" className="fixed inset-0 z-[var(--fc-layer-modal-content)] flex items-center justify-center">
                <div className="absolute inset-0 bg-black bg-opacity-50" onClick={() => setAttendeesOpen(false)}></div>
                <div className="relative bg-white rounded-lg shadow-xl max-w-3xl w-full mx-4 p-6">
                  <div className="flex items-center justify-between mb-4">
                    <h4 id="attendees-title" className="text-xl font-semibold">Attendees ({attendees.length})</h4>
                    <button onClick={() => setAttendeesOpen(false)} className="text-gray-600 hover:text-gray-900" aria-label="Close attendees list">✕</button>
                  </div>
                  {attendees.length > 0 ? (
                    <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-4 max-h-96 overflow-auto">
                      {normalizedAttendees.map((attendee) => (
                        <Link
                          to={attendee.profileId ? `/profile/${attendee.profileId}` : '#'}
                          key={attendee.id}
                          className="flex items-center gap-3 p-2 rounded hover:bg-gray-50"
                        >
                          <div className="w-12 h-12 rounded-full overflow-hidden bg-gray-100">
                            <ImageWithFallback
                              src={attendee.avatar}
                              alt={attendee.name}
                              className="w-12 h-12"
                              placeholderSrc="/default-avatar.svg"
                              emptyMessage="Profile image to be uploaded"
                            />
                          </div>
                          <div>
                            <p className="font-semibold text-sm text-gray-800">{attendee.name}</p>
                            {attendee.role && <p className="text-xs text-gray-500">{attendee.role}</p>}
                          </div>
                        </Link>
                      ))}
                    </div>
                  ) : (
                    <div className="text-center py-8">
                      <Users className="w-12 h-12 text-gray-400 mx-auto mb-3" />
                      <p className="text-gray-500 font-medium">No attendees yet</p>
                      <p className="text-gray-400 text-sm mt-1">Be the first to register for this event!</p>
                      {!iAmAttendee && !eventEnded && (
                        <button
                          onClick={() => setAttendeesOpen(false)}
                          className="mt-4 px-4 py-2 text-sm font-medium text-white bg-ocean-600 rounded-lg hover:bg-ocean-700"
                        >
                          Register Now
                        </button>
                      )}
                    </div>
                  )}
                </div>
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
};

export default EventDetail;
