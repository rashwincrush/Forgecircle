import { useState, useEffect, useCallback } from 'react';
import { supabase } from '@/lib/supabase';
import { MapPin, Video, Users, Clock } from 'lucide-react';

export default function EventsPage() {
  const [events, setEvents] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [filter, setFilter] = useState('upcoming');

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
    } catch (e) {
      setError(e.message || 'Failed to load events');
    } finally {
      setLoading(false);
    }
  }, [filter]);

  useEffect(() => {
    fetchEvents();
  }, [fetchEvents]);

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
              filter === 'upcoming'
                ? 'bg-brand-600 text-white'
                : 'bg-white text-gray-600 hover:bg-gray-100'
            }`}
          >
            Upcoming
          </button>
          <button
            onClick={() => setFilter('past')}
            className={`rounded-lg px-4 py-2 text-sm font-medium transition ${
              filter === 'past'
                ? 'bg-brand-600 text-white'
                : 'bg-white text-gray-600 hover:bg-gray-100'
            }`}
          >
            Past
          </button>
        </div>
      </div>

      {loading ? (
        <div className="flex justify-center py-12">
          <div className="h-8 w-8 animate-spin rounded-full border-4 border-brand-200 border-t-brand-600" />
        </div>
      ) : error ? (
        <div className="rounded-lg bg-red-50 p-4 text-sm text-red-700">{error}</div>
      ) : events.length === 0 ? (
        <div className="rounded-xl border border-dashed border-gray-300 p-12 text-center text-gray-500">
          No {filter} events found.
        </div>
      ) : (
        <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
          {events.map((event) => (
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
                  <button className="mt-4 w-full rounded-lg bg-brand-600 px-4 py-2 text-sm font-semibold text-white transition hover:bg-brand-700">
                    Register
                  </button>
                )}
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
