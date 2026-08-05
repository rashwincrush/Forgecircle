import React, { useState, useEffect, useCallback } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';
import { LoadingSpinner, EmptyState } from '../shared/ListStates';
import { ErrorBoundary } from '../shared/ErrorBoundary';
import {
  CalendarIcon,
  MapPinIcon,
  UsersIcon,
  PlusIcon,
} from '@heroicons/react/24/outline';

// ─── Event Card ───
const EventCard = ({ event, onView }) => {
  const isLive = isEventLiveNow(event);
  const statusBg = isLive ? '#DCFCE7' : '#EEF3FF';
  const statusText = isLive ? '#1e293b' : '#2E4FB8';
  const statusLabel = isLive ? 'Live' : 'Upcoming';

  const capacity = event.max_attendees || 200;
  const rsvpCount = event._rsvpCount || 0;
  const pct = Math.min(100, Math.round((rsvpCount / capacity) * 100));

  return (
    <div className="fc-card p-5 flex flex-col">
      {/* Status pills */}
      <div className="flex gap-2 mb-3">
        <span className="fc-pill text-xs" style={{ background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)' }}>
          {event.category || 'Event'}
        </span>
        <span className="fc-pill text-xs" style={{ background: statusBg, color: statusText }}>
          {statusLabel}
        </span>
      </div>

      {/* Title */}
      <h3 className="text-lg font-bold fc-heading mb-2 line-clamp-2">{event.title}</h3>

      {/* Date + Location */}
      <div className="flex items-center gap-2 text-sm fc-body mb-1">
        <CalendarIcon className="w-4 h-4 fc-muted flex-shrink-0" />
        <span>{formatEventDate(event)}</span>
      </div>
      <div className="flex items-center gap-2 text-sm fc-muted mb-4">
        <MapPinIcon className="w-4 h-4 fc-muted flex-shrink-0" />
        <span>{event.venue || event.location || (event.is_virtual ? 'Virtual' : 'Venue TBA')}</span>
      </div>

      {/* RSVP count */}
      <div className="flex items-center gap-2 mb-3">
        <span className="fc-pill text-xs">
          <UsersIcon className="w-3 h-3 inline mr-1" />
          {rsvpCount} RSVPs
        </span>
      </div>

      {/* Capacity bar */}
      <div className="mb-4">
        <p className="text-xs fc-muted mb-1">Capacity: {rsvpCount} / {capacity}</p>
        <div className="h-2 rounded-full bg-[var(--fc-divider)] overflow-hidden">
          <div
            className="h-full rounded-full transition-all duration-500"
            style={{ width: `${Math.max(2, pct)}%`, background: 'var(--fc-accent-teal, #55B5A6)' }}
          />
        </div>
      </div>

      {/* Actions */}
      <div className="flex gap-2 mt-auto">
        <button
          onClick={() => onView(event)}
          className="flex-1 text-sm font-semibold py-2 px-3 rounded-xl bg-[var(--fc-surface-soft)] hover:bg-[var(--fc-primary-soft)] transition-colors fc-body"
        >
          Attendees
        </button>
        <button
          onClick={() => onView(event)}
          className="flex-1 text-sm font-semibold py-2 px-3 rounded-xl bg-[var(--fc-surface-soft)] hover:bg-[var(--fc-primary-soft)] transition-colors fc-body"
        >
          Analytics
        </button>
      </div>
    </div>
  );
};

// ─── Helpers ───
function isEventLiveNow(event) {
  if (!event.start_date) return false;
  const now = new Date();
  const eventStart = new Date(event.start_date);
  const eventEnd = event.end_date ? new Date(event.end_date) : new Date(eventStart.getTime() + 4 * 60 * 60 * 1000);
  return now >= eventStart && now <= eventEnd;
}

function formatEventDate(event) {
  if (!event.start_date) return 'Date TBA';
  const d = new Date(event.start_date);
  const dateStr = d.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' });
  const timeStr = d.toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit' });
  return `${dateStr} · ${timeStr}`;
}

// ─── Stat Item ───
const StatItem = ({ value, label }) => (
  <div className="text-center">
    <p className="text-2xl font-bold fc-heading">{value}</p>
    <p className="text-xs fc-muted mt-1">{label}</p>
  </div>
);

// ─── Main EmployerHostedEvents ───
const EmployerHostedEvents = () => {
  const { user } = useAuth();
  const navigate = useNavigate();
  const [loading, setLoading] = useState(true);
  const [events, setEvents] = useState([]);
  const [rsvpCounts, setRsvpCounts] = useState({});

  const employerId = user?.id;

  const fetchHostedEvents = useCallback(async () => {
    if (!employerId) return;
    setLoading(true);
    try {
      // Fetch events organized by this employer
      // Use actual schema columns: start_date, end_date, venue, max_attendees, etc.
      const { data, error } = await supabase
        .from('events')
        .select('id, title, start_date, end_date, venue, location, is_virtual, status, category, max_attendees, is_approved, approval_status, organizer_id, created_by')
        .or(`organizer_id.eq.${employerId},created_by.eq.${employerId}`)
        .order('start_date', { ascending: false });

      if (error) throw error;

      const allEvents = data || [];
      setEvents(allEvents);

      // Fetch RSVP counts for each event from event_rsvps (NOT event_registrations)
      if (allEvents.length > 0) {
        const eventIds = allEvents.map(e => e.id);
        const { data: rsvps, error: rsvpError } = await supabase
          .from('event_rsvps')
          .select('event_id')
          .in('event_id', eventIds);

        if (!rsvpError && rsvps) {
          const counts = {};
          rsvps.forEach(r => {
            counts[r.event_id] = (counts[r.event_id] || 0) + 1;
          });
          setRsvpCounts(counts);
        }
      }
    } catch (err) {
      logger.error('EmployerHostedEvents: Failed to fetch:', err);
      toast.error('Failed to load hosted events.');
    } finally {
      setLoading(false);
    }
  }, [employerId]);

  useEffect(() => {
    fetchHostedEvents();
  }, [fetchHostedEvents]);

  const handleView = (event) => {
    navigate(`/events/${event.id}`);
  };

  if (loading) return <LoadingSpinner message="Loading hosted events..." />;

  const upcoming = events.filter(e => !isEventLiveNow(e) && new Date(e.start_date) >= new Date());
  const live = events.filter(e => isEventLiveNow(e));
  const past = events.filter(e => new Date(e.start_date) < new Date() && !isEventLiveNow(e));
  const totalRsvps = Object.values(rsvpCounts).reduce((a, b) => a + b, 0);

  // Attach RSVP counts to events
  const eventsWithRsvps = events.map(e => ({ ...e, _rsvpCount: rsvpCounts[e.id] || 0 }));

  return (
    <ErrorBoundary>
      <div className="max-w-7xl mx-auto px-4 py-6">
        {/* Breadcrumb */}
        <p className="text-sm fc-muted mb-2">Events / Hosted Events</p>
        <div className="flex items-start justify-between">
          <div>
            <h1 className="text-3xl sm:text-4xl font-bold fc-heading tracking-tight">
              Hosted Events
            </h1>
            <p className="text-base fc-body mt-2">
              Manage your recruitment drives, job fairs, and campus events
            </p>
          </div>
          <button
            onClick={() => navigate('/events/create')}
            className="fc-btn-primary inline-flex items-center gap-2 px-4 py-2 text-sm flex-shrink-0"
          >
            <PlusIcon className="w-4 h-4" />
            Create Event
          </button>
        </div>

        {/* Stats row */}
        <div className="fc-card p-4 mt-6">
          <div className="grid grid-cols-4 gap-4">
            <StatItem value={upcoming.length} label="Upcoming" />
            <StatItem value={live.length} label="Live Now" />
            <StatItem value={past.length} label="Past Events" />
            <StatItem value={totalRsvps} label="Total RSVPs" />
          </div>
        </div>

        {/* Event cards or empty state */}
        {events.length === 0 ? (
          <div className="mt-6">
            <EmptyState
              iconType="events"
              title="No hosted events yet"
              description="Your recruitment drives, webinars, and campus events will appear here. Create your first event to get started."
              actionLabel="Create Event"
              onAction={() => navigate('/events/create')}
            />
          </div>
        ) : (
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6 mt-6">
            {eventsWithRsvps.map(event => (
              <EventCard key={event.id} event={event} onView={handleView} />
            ))}
          </div>
        )}
      </div>
    </ErrorBoundary>
  );
};

export default EmployerHostedEvents;
