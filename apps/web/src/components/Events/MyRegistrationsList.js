import React, { useMemo } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { useMyRegistrations } from '../../hooks/useEventData';
import { useMyEventPayments, paymentStatusLabels, paymentStatusColors } from '../../hooks/usePayments';
import LoadingSpinner from '../common/LoadingSpinner';
import ImageWithFallback from '../common/ImageWithFallback';
import { Calendar, MapPin } from 'lucide-react';

const MyRegistrationsList = () => {
  const { user } = useAuth();
  const { data: registrations, isLoading, error } = useMyRegistrations(user?.id);

  // Fetch payment records for all registered events
  const eventIds = useMemo(() => {
    if (!Array.isArray(registrations)) return [];
    return registrations.map((r) => r.id).filter(Boolean);
  }, [registrations]);

  const { data: paymentRecords } = useMyEventPayments(user?.id, eventIds);

  const paymentByEventId = useMemo(() => {
    const map = {};
    if (!Array.isArray(paymentRecords)) return map;
    paymentRecords.forEach((rec) => {
      if (rec.event_id) map[rec.event_id] = rec;
    });
    return map;
  }, [paymentRecords]);

  if (!user) {
    return null;
  }

  if (isLoading) {
    return <LoadingSpinner message="Loading your registrations..." />;
  }

  if (error) {
    return (
      <div className="p-4 text-center text-red-600">
        Failed to load your registrations.
      </div>
    );
  }

  const events = Array.isArray(registrations) ? registrations : [];

  return (
    <div className="max-w-5xl mx-auto px-4 py-8">
      <h1 className="text-2xl font-bold text-gray-900 mb-6">My Registrations</h1>
      {events.length === 0 ? (
        <div className="text-center text-gray-500 py-12">
          <p>You haven't registered for any events yet.</p>
          <Link to="/events" className="text-ocean-600 hover:underline mt-2 inline-block">
            Browse events
          </Link>
        </div>
      ) : (
        <div className="space-y-4">
          {events.map((ev) => {
            const payment = paymentByEventId[ev.id];
            const pStatus = payment?.status;
            const pLabel = pStatus ? (paymentStatusLabels[pStatus] || pStatus) : null;
            const pColor = pStatus ? (paymentStatusColors[pStatus] || 'bg-gray-100 text-gray-800') : null;
            const startDate = ev.start_date
              ? new Date(ev.start_date).toLocaleDateString(undefined, {
                  weekday: 'short',
                  month: 'short',
                  day: 'numeric',
                  year: 'numeric',
                })
              : 'Date TBD';

            return (
              <Link
                key={ev.id}
                to={`/events/${ev.id}`}
                className="block bg-white rounded-lg border p-4 hover:shadow-md transition-shadow"
              >
                <div className="flex flex-col sm:flex-row sm:items-start sm:justify-between gap-2">
                  <div className="flex-1 min-w-0">
                    <h3 className="text-lg font-semibold text-gray-900 truncate">{ev.title}</h3>
                    <div className="flex items-center text-gray-600 text-sm mt-1">
                      <Calendar className="w-4 h-4 mr-2 text-blue-500" />
                      {startDate}
                    </div>
                    {(ev.venue || ev.address) && (
                      <div className="flex items-center text-gray-600 text-sm mt-1">
                        <MapPin className="w-4 h-4 mr-2 text-red-500" />
                        <span className="truncate">{[ev.venue, ev.address].filter(Boolean).join(', ')}</span>
                      </div>
                    )}
                    <div className="mt-2 flex items-center gap-2">
                      <span className="px-2 py-0.5 text-xs font-medium bg-blue-50 text-blue-700 rounded-full">
                        {ev.my_attendance_status || 'Registered'}
                      </span>
                      {pLabel && pColor && (
                        <span className={`px-2 py-0.5 text-xs font-medium rounded-full ${pColor}`}>
                          {pLabel}
                        </span>
                      )}
                      {ev.has_cost && !pLabel && (
                        <span className="px-2 py-0.5 text-xs font-medium bg-slate-50 text-slate-700 rounded-full">
                          Payment Pending
                        </span>
                      )}
                    </div>
                  </div>
                  <ImageWithFallback
                    src={ev.featured_image_url}
                    alt={ev.title}
                    className="w-20 h-20 rounded-lg flex-shrink-0"
                    placeholderSrc="/event-placeholder.svg"
                    emptyMessage=""
                    style={{ objectFit: 'cover' }}
                  />
                </div>
              </Link>
            );
          })}
        </div>
      )}
    </div>
  );
};

export default MyRegistrationsList;
