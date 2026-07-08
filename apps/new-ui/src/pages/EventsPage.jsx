import { useState, useEffect, useCallback } from 'react';
import { supabase } from '@/lib/supabase';
import { useAuth } from '@/contexts/AuthContext';
import { useToast } from '@/components/Toast';
import { MapPin, Video, Users, Clock, CheckCircle, CalendarPlus, CalendarX } from 'lucide-react';
import { ListSkeleton } from '@/components/Skeletons';
import EmptyState from '@/components/EmptyState';

export default function EventsPage() {
  const { user } = useAuth();
  const toast = useToast();
  const [events, setEvents] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [filter, setFilter] = useState('upcoming');
  const [rsvpStatus, setRsvpStatus] = useState({});
  const [rsvpLoading, setRsvpLoading] = useState({});

  const fetchEvents = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const now = new Date().toISOString();
      let query = supabase
        .from('events')
        .select('id, title, description, start_date, end_date, venue, is_virtual, category, max_attendees, slug')
        .eq('is_published', true)
        .order('start_date', { ascending: filter === 'upcoming' });

      if (filter === 'upcoming') {
        query = query.gte('start_date', now);
      } else {
        query = query.lt('start_date', now);
      }

      const { data, err } = await query.limit(30);
      if (err) throw err;
      setEvents(data || []);

      if (user && data?.length > 0) {
        const eventIds = data.map((e) => e.id);
        const { data: rsvps } = await supabase
          .from('event_rsvps')
          .select('event_id, attendance_status')
          .eq('user_id', user.id)
          .in('event_id', eventIds);
        const statusMap = {};
        (rsvps || []).forEach((r) => {
          statusMap[r.event_id] = r.attendance_status;
        });
        setRsvpStatus(statusMap);
      }
    } catch (e) {
      setError(e.message || 'Failed to load events');
    } finally {
      setLoading(false);
    }
  }, [filter, user]);

  useEffect(() => {
    fetchEvents();
  }, [fetchEvents]);

  const handleRSVP = async (eventId) => {
    if (!user) return;
    const prevStatus = rsvpStatus[eventId];
    setRsvpLoading({ ...rsvpLoading, [eventId]: true });
    setError(null);
    try {
      const currentStatus = rsvpStatus[eventId];
      if (currentStatus === 'going') {
        setRsvpStatus({ ...rsvpStatus, [eventId]: null });
        const { err } = await supabase
          .from('event_rsvps')
          .delete()
          .eq('event_id', eventId)
          .eq('user_id', user.id);
        if (err) {
          setRsvpStatus({ ...rsvpStatus, [eventId]: prevStatus });
          throw err;
        }
        toast.success('RSVP cancelled');
      } else {
        const event = events.find((e) => e.id === eventId);
        if (event?.start_date && new Date(event.start_date) < new Date()) {
          toast.warning('Cannot RSVP to a past event.');
          return;
        }
        if (event?.max_attendees) {
          const { count, err: countErr } = await supabase
            .from('event_rsvps')
            .select('id', { count: 'exact', head: true })
            .eq('event_id', eventId)
            .eq('attendance_status', 'going');
          if (countErr) throw countErr;
          if (count >= event.max_attendees) {
            toast.warning('This event is at full capacity.');
            return;
          }
        }
        setRsvpStatus({ ...rsvpStatus, [eventId]: 'going' });
        const { err } = await supabase
          .from('event_rsvps')
          .upsert({
            event_id: eventId,
            user_id: user.id,
            attendance_status: 'going',
            is_waitlisted: false,
          });
        if (err) {
          setRsvpStatus({ ...rsvpStatus, [eventId]: prevStatus });
          throw err;
        }
        toast.success('You are registered for this event!');
      }
    } catch (e) {
      setError(e.message || 'Failed to update RSVP');
      toast.error('Failed to update RSVP');
    } finally {
      setRsvpLoading({ ...rsvpLoading, [eventId]: false });
    }
  };

  const formatDate = (dateStr) => {
    return new Date(dateStr).toLocaleDateString('en-US', {
      month: 'short',
      day: 'numeric',
      year: 'numeric',
      hour: '2-digit',
      minute: '2-digit',
    });
  };

  return (
    <div>
      <div className="mb-6 flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-gray-900">Events</h1>
          <p className="mt-1 text-sm text-gray-600">Discover and register for alumni events</p>
        </div>
        <div className="flex gap-2">
          <button
            onClick={() => setFilter('upcoming')}
            className={`rounded-lg px-4 py-2 text-sm font-medium transition ${
              filter === 'upcoming' ? 'bg-brand-600 text-white' : 'bg-white text-gray-600 hover:bg-gray-100'
            }`}
          >
            Upcoming
          </button>
          <button
            onClick={() => setFilter('past')}
            className={`rounded-lg px-4 py-2 text-sm font-medium transition ${
              filter === 'past' ? 'bg-brand-600 text-white' : 'bg-white text-gray-600 hover:bg-gray-100'
            }`}
          >
            Past
          </button>
        </div>
      </div>

      {error && <div className="mb-4 rounded-lg bg-red-50 p-3 text-sm text-red-700">{error}</div>}

      {loading ? (
        <ListSkeleton count={4} />
      ) : events.length === 0 ? (
        <EmptyState
          type="events"
          title={`No ${filter} events`}
          message={filter === 'upcoming' ? 'Check back soon for new events.' : 'No past events to display.'}
        />
      ) : (
        <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
          {events.map((event) => {
            const isRegistered = rsvpStatus[event.id] === 'going';
            const isLoading = rsvpLoading[event.id];
            return (
              <div
                key={event.id}
                className="overflow-hidden rounded-xl border border-gray-200 bg-white shadow-sm transition hover:shadow-md"
              >
                <div className="p-6">
                  <div className="mb-3 flex items-start justify-between">
                    <h3 className="text-lg font-semibold text-gray-900">{event.title}</h3>
                    {event.category && (
                      <span className="rounded-full bg-brand-50 px-2.5 py-0.5 text-xs font-medium text-brand-700">
                        {event.category}
                      </span>
                    )}
                  </div>
                  {event.description && (
                    <p className="mb-4 line-clamp-2 text-sm text-gray-600">{event.description}</p>
                  )}
                  <div className="space-y-2 text-sm text-gray-600">
                    <div className="flex items-center gap-2">
                      <Clock className="h-4 w-4 text-gray-400" />
                      <span>{formatDate(event.start_date)}</span>
                    </div>
                    {event.is_virtual ? (
                      <div className="flex items-center gap-2">
                        <Video className="h-4 w-4 text-gray-400" />
                        <span>Virtual Event</span>
                      </div>
                    ) : (
                      event.venue && (
                        <div className="flex items-center gap-2">
                          <MapPin className="h-4 w-4 text-gray-400" />
                          <span>{event.venue}</span>
                        </div>
                      )
                    )}
                    {event.max_attendees && (
                      <div className="flex items-center gap-2">
                        <Users className="h-4 w-4 text-gray-400" />
                        <span>Max {event.max_attendees} attendees</span>
                      </div>
                    )}
                  </div>
                  {filter === 'upcoming' && (
                    <button
                      onClick={() => handleRSVP(event.id)}
                      disabled={isLoading}
                      aria-label={isRegistered ? `Cancel RSVP for ${event.title}` : `RSVP for ${event.title}`}
                      className={`mt-4 flex w-full items-center justify-center gap-2 rounded-lg px-4 py-2 text-sm font-semibold transition disabled:opacity-60 ${
                        isRegistered
                          ? 'border border-gray-300 bg-white text-gray-600 hover:bg-gray-50'
                          : 'bg-brand-600 text-white hover:bg-brand-700'
                      }`}
                    >
                      {isRegistered ? (
                        <>
                          <CheckCircle className="h-4 w-4 text-green-600" />
                          Registered — Click to cancel
                          <CalendarX className="h-4 w-4" />
                        </>
                      ) : (
                        <>
                          <CalendarPlus className="h-4 w-4" />
                          Register Now
                        </>
                      )}
                    </button>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}
