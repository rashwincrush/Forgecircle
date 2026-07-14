import React from 'react';
import { useNavigate } from 'react-router-dom';
import ImageWithFallback from '../common/ImageWithFallback';
import { parseISO, format } from 'date-fns';
import { utcToZonedTime } from 'date-fns-tz';
import { computeEventTimelineFlags } from '../../utils/eventsStatus';

/**
 * EventCard Component - Grid view representation of an event
 *
 * Displays event information in a card layout with:
 * - Featured image strip
 * - Title with optional admin edit button
 * - Status and format chips
 * - Date/time and location metadata
 * - Attendee count and primary CTA
 *
 * @param {Object} props
 * @param {Object} props.event - Event data from Supabase
 * @param {boolean} props.isAdmin - Whether current user is admin
 * @param {number} props.attendeesCount - Number of attendees
 * @param {Function} props.onNavigateToDetail - Callback to navigate to event detail
 * @param {Function} props.onNavigateToEdit - Callback to navigate to event edit (admin only)
 */
const EventCard = ({
  event,
  isAdmin = false,
  attendeesCount = 0,
  onNavigateToDetail,
  onNavigateToEdit
}) => {
  const navigate = useNavigate();
  // Compute event status
  const { statusLabel } = computeEventTimelineFlags(event);

  // Status color mapping
  const getStatusColor = (status) => {
    switch (status.toLowerCase()) {
      case 'happening now':
        return 'success';
      case 'upcoming':
        return 'info';
      case 'past':
        return 'default';
      default:
        return 'primary';
    }
  };

  // Approval status for admin
  const getApprovalChipProps = (approvalStatus, isPublished) => {
    if (!isPublished) {
      return { label: 'Draft', color: 'warning' };
    }
    switch ((approvalStatus || '').toLowerCase()) {
      case 'approved':
        return { label: 'Approved', color: 'success' };
      case 'pending':
        return { label: 'Pending', color: 'warning' };
      case 'rejected':
        return { label: 'Rejected', color: 'error' };
      default:
        return null;
    }
  };

  // Format location for display
  const formatLocationShort = (venue, address, eventType) => {
    if (eventType === 'virtual') return 'Online Event';
    if (venue && venue.toLowerCase() === 'online') return 'Online Event';

    let city = '';
    if (address) {
      const parts = address.split(',').map(p => p.trim());
      city = parts.length > 1 ? parts[parts.length - 2] || parts[parts.length - 1] : parts[0];
    }

    const shortVenue = venue ? (venue.length > 20 ? venue.substring(0, 20) + '...' : venue) : '';

    if (city && shortVenue) return `${city} · ${shortVenue}`;
    if (city) return city;
    if (shortVenue) return shortVenue;
    return eventType === 'hybrid' ? 'Hybrid Event' : 'Location TBD';
  };

  const formatLocation = (venue, address, eventType) => {
    if (eventType === 'virtual') return 'Online Event';
    if (venue && venue.toLowerCase() === 'online') return 'Online Event';
    if (venue && address) return `${venue}, ${address}`;
    return venue || address || (eventType === 'hybrid' ? 'Hybrid Event' : 'Location not specified');
  };

  // Derived data
  const statusColor = getStatusColor(statusLabel);
  const approvalProps = isAdmin ? getApprovalChipProps(event.approval_status, event.is_published) : null;

  // Format date/time in IST
  const istZone = 'Asia/Kolkata';
  const startDateIST = utcToZonedTime(parseISO(event.start_date), istZone);
  const dateStr = format(startDateIST, 'EEE');
  const dayStr = format(startDateIST, 'dd MMM yyyy');
  const timeStr = format(startDateIST, 'h:mm a');

  const locationShort = formatLocationShort(event.venue, event.address, event.event_type);
  const locationFull = formatLocation(event.venue, event.address, event.event_type);

  // Determine format chip label
  let formatLabel = 'In-person';
  if (event.event_type === 'virtual') formatLabel = 'Virtual';
  else if (event.event_type === 'hybrid') formatLabel = 'Hybrid';

  const handleCardClick = (e) => {
    // Don't navigate if clicking on buttons or links
    if (!e.target.closest('button') && !e.target.closest('a[href*="edit"]')) {
      onNavigateToDetail(event.id);
    }
  };

  const handleEditClick = (e) => {
    e.stopPropagation();
    onNavigateToEdit(event.id);
  };

  const handleViewDetailsClick = (e) => {
    e.stopPropagation();
    onNavigateToDetail(event.id);
  };

  const statusChipClasses = {
    success: 'bg-green-100 text-green-800',
    info: 'bg-ocean-100 text-ocean-800',
    default: 'bg-slate-200 text-slate-700',
    primary: 'bg-ocean-600 text-white',
  };

  const approvalChipClasses = {
    success: 'bg-green-100 text-green-800',
    warning: 'bg-amber-500 text-white',
    error: 'bg-red-100 text-red-800',
  };

  return (
    <article
      aria-label={`Event: ${event.title}`}
      onClick={handleCardClick}
      className="rounded-lg border border-slate-200 bg-white flex flex-col overflow-hidden h-full cursor-pointer transition-transform duration-200 hover:-translate-y-1 hover:shadow-lg"
    >
      {/* Image cover with 16:9 aspect ratio and overlayed status chips */}
      <div className="relative w-full overflow-hidden" style={{ aspectRatio: '16 / 9', borderRadius: '8px 8px 0 0' }}>
        <ImageWithFallback
          src={event.featured_image_url}
          alt={event.title}
          className="w-full h-full"
          placeholderSrc="/event-placeholder.svg"
          emptyMessage=""
          style={{ objectFit: 'cover', width: '100%', height: '100%' }}
        />

        {/* Bottom gradient overlay with status / format / approval */}
        <div
          className="absolute left-0 right-0 bottom-0 flex items-end px-3 pb-3"
          style={{
            height: '40%',
            background: 'linear-gradient(to top, rgba(0,0,0,0.8), rgba(0,0,0,0))',
          }}
        >
          <div className="flex gap-1.5 flex-wrap items-center">
            <span
              className={`rounded-full px-2 py-0.5 text-xs font-medium ${statusChipClasses[statusColor]}`}
            >
              {statusLabel}
            </span>
            <span
              className="rounded-full px-2 py-0.5 text-xs font-normal border border-white/70 text-white/85"
            >
              {formatLabel}
            </span>
            {isAdmin && approvalProps && (
              <span
                className={`rounded-full px-2 py-0.5 text-xs font-medium ${approvalChipClasses[approvalProps.color]}`}
              >
                {approvalProps.label}
              </span>
            )}
          </div>
        </div>
      </div>

      <div className="p-4 flex flex-col flex-grow gap-1.25">
        {/* Header Row: Title */}
        <div>
          <h3
            title={event.title}
            className="font-semibold text-slate-900 leading-snug overflow-hidden"
            style={{
              fontSize: '1.15rem',
              display: '-webkit-box',
              WebkitLineClamp: 2,
              WebkitBoxOrient: 'vertical',
              textOverflow: 'ellipsis',
            }}
          >
            {event.title}
          </h3>
        </div>

        {/* Meta Row: Date & Time */}
        <div className="flex items-center gap-1.5 text-slate-600">
          <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" strokeWidth={1.5} stroke="currentColor" className="w-4 h-4">
            <path strokeLinecap="round" strokeLinejoin="round" d="M6.75 3v2.25M17.25 3v2.25M3 18.75V7.5a2.25 2.25 0 0 1 2.25-2.25h13.5A2.25 2.25 0 0 1 21 7.5v11.25m-18 0A2.25 2.25 0 0 0 5.25 21h13.5A2.25 2.25 0 0 0 21 18.75m-18 0v-7.5A2.25 2.25 0 0 1 5.25 9h13.5A2.25 2.25 0 0 1 21 11.25v7.5" />
          </svg>
          <p className="text-sm font-medium">
            {dateStr} • {dayStr} • {timeStr} IST
          </p>
        </div>

        {/* Meta Row: Location */}
        <div title={locationFull} className="flex items-center gap-1.5 text-slate-600">
          <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" strokeWidth={1.5} stroke="currentColor" className="w-4 h-4">
            <path strokeLinecap="round" strokeLinejoin="round" d="M15 10.5a3 3 0 1 1-6 0 3 3 0 0 1 6 0Z" />
            <path strokeLinecap="round" strokeLinejoin="round" d="M19.5 10.5c0 7.142-7.5 11.25-7.5 11.25S4.5 17.642 4.5 10.5a7.5 7.5 0 1 1 15 0Z" />
          </svg>
          <p className="text-sm overflow-hidden text-ellipsis whitespace-nowrap">
            {locationShort}
          </p>
        </div>

        {/* Spacer */}
        <div className="flex-grow" />

        {/* Footer Row: Attendees + CTA */}
        <div className="flex justify-between items-center mt-1">
          <div className="flex items-center gap-0.5 text-slate-400">
            <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" strokeWidth={1.5} stroke="currentColor" className="w-3.5 h-3.5">
              <path strokeLinecap="round" strokeLinejoin="round" d="M15 19.128a9.38 9.38 0 0 0 2.625.372 9.337 9.337 0 0 0 4.121-.952 4.125 4.125 0 0 0-7.533-2.243m15.482 0a9.376 9.376 0 0 0-2.625.372 9.337 9.337 0 0 1-4.121-.952 4.125 4.125 0 0 1 7.533-2.243M4.5 9.75a3.75 3.75 0 1 1 7.5 0 3.75 3.75 0 0 1-7.5 0ZM15 9.75a3.75 3.75 0 1 1 7.5 0 3.75 3.75 0 0 1-7.5 0Z" />
            </svg>
            <p className="text-xs">
              {attendeesCount || 0} attending
            </p>
          </div>
          <div className="flex gap-2 items-center">
            {/* Show "Give Feedback" button for past events the user attended */}
            {statusLabel.toLowerCase() === 'past' && event.user_rsvp_status && (
              <button
                aria-label={`Give feedback for ${event.title}`}
                onClick={(e) => {
                  e.stopPropagation();
                  navigate(`/events/${event.id}/feedback`);
                }}
                className="rounded-lg border border-slate-300 text-slate-700 font-medium px-3 py-1.5 text-sm hover:bg-slate-50"
              >
                Feedback
              </button>
            )}
            {isAdmin && (
              <button
                title={`Edit event: ${event.title}`}
                aria-label={`Edit event ${event.title}`}
                onClick={handleEditClick}
                className="rounded-full p-1.5 text-slate-500 hover:text-ocean-600 hover:bg-slate-100"
              >
                <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" strokeWidth={1.5} stroke="currentColor" className="w-4 h-4">
                  <path strokeLinecap="round" strokeLinejoin="round" d="m16.862 4.487 1.687-1.688a1.875 1.875 0 1 1 2.652 2.652L10.582 16.07a4.5 4.5 0 0 1-1.897 1.13L6 18l.8-2.685a4.5 4.5 0 0 1 1.13-1.897l8.932-8.931Zm0 0L19.5 7.125" />
                </svg>
              </button>
            )}
            <button
              aria-label={`View details for ${event.title}`}
              onClick={handleViewDetailsClick}
              className="rounded-lg bg-ocean-600 text-white font-medium px-3 py-1.5 text-sm hover:bg-ocean-700"
            >
              View details
            </button>
          </div>
        </div>
      </div>
    </article>
  );
};

export default EventCard;
