import React from 'react';
import { useNavigate } from 'react-router-dom';
import ImageWithFallback from '../common/ImageWithFallback';
import { parseISO, format } from 'date-fns';
import { utcToZonedTime } from 'date-fns-tz';
import { computeEventTimelineFlags } from '../../utils/eventsStatus';

const CalendarIcon = ({ className = '' }) => (
  <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" strokeWidth={1.5} stroke="currentColor" className={className}>
    <path strokeLinecap="round" strokeLinejoin="round" d="M6.75 3v2.25M17.25 3v2.25M3 18.75V7.5a2.25 2.25 0 0 1 2.25-2.25h13.5A2.25 2.25 0 0 1 21 7.5v11.25m-18 0A2.25 2.25 0 0 0 5.25 21h13.5A2.25 2.25 0 0 0 21 18.75m-18 0v-7.5A2.25 2.25 0 0 1 5.25 9h13.5A2.25 2.25 0 0 1 21 11.25v7.5" />
  </svg>
);

const LocationIcon = ({ className = '' }) => (
  <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" strokeWidth={1.5} stroke="currentColor" className={className}>
    <path strokeLinecap="round" strokeLinejoin="round" d="M15 10.5a3 3 0 1 1-6 0 3 3 0 0 1 6 0Z" />
    <path strokeLinecap="round" strokeLinejoin="round" d="M19.5 10.5c0 7.142-7.5 11.25-7.5 11.25S4.5 17.642 4.5 10.5a7.5 7.5 0 1 1 15 0Z" />
  </svg>
);

const PeopleIcon = ({ className = '' }) => (
  <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" strokeWidth={1.5} stroke="currentColor" className={className}>
    <path strokeLinecap="round" strokeLinejoin="round" d="M15 19.128a9.38 9.38 0 0 0 2.625.372 9.337 9.337 0 0 0 4.121-.952 4.125 4.125 0 0 0-7.533-2.309m-2.625.372a9.337 9.337 0 0 1-4.121-.952 4.125 4.125 0 0 1 7.533-2.309M15 19.128v-.003c0-1.113-.285-2.16-.786-3.07M15 19.128v.106A12.318 12.318 0 0 1 8.624 21c-2.331 0-4.512-.645-6.374-1.766l-.115-.074a9.337 9.337 0 0 1 4.121-.952m0 0a9.337 9.337 0 0 1 4.121.952M12 6.375a3 3 0 1 1-6 0 3 3 0 0 1 6 0Zm6 3a2.25 2.25 0 1 1-4.5 0 2.25 2.25 0 0 1 4.5 0Zm-13.5 0a2.25 2.25 0 1 1-4.5 0 2.25 2.25 0 0 1 4.5 0Z" />
  </svg>
);

const EditIcon = ({ className = '' }) => (
  <svg xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24" strokeWidth={1.5} stroke="currentColor" className={className}>
    <path strokeLinecap="round" strokeLinejoin="round" d="m16.862 4.487 1.687-1.688a1.875 1.875 0 1 1 2.652 2.652L10.582 16.07a4.5 4.5 0 0 1-1.897 1.13L6 18l.8-2.685a4.5 4.5 0 0 1 1.13-1.897l8.932-8.931Zm0 0L19.5 7.125" />
  </svg>
);

const statusChipClasses = {
  success: 'bg-green-100 text-green-800',
  info: 'bg-ocean-100 text-ocean-800',
  default: 'bg-slate-100 text-slate-700',
  primary: 'bg-ocean-600 text-white',
  warning: 'bg-slate-100 text-slate-800',
  error: 'bg-red-100 text-red-800',
};

const approvalChipClasses = {
  success: 'bg-green-100 text-green-800',
  warning: 'bg-slate-100 text-slate-800',
  error: 'bg-red-100 text-red-800',
};

/**
 * EventRow Component - List view representation of an event
 *
 * Displays event information in a horizontal list layout with:
 * - Thumbnail image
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
const EventRow = ({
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
  const approvalProps = (isAdmin || event.is_organizer) ? getApprovalChipProps(event.approval_status, event.is_published) : null;

  // Format date/time in IST
  const istZone = 'Asia/Kolkata';
  const startDateIST = utcToZonedTime(parseISO(event.start_date), istZone);

  const locationShort = formatLocationShort(event.venue, event.address, event.event_type);
  // eslint-disable-next-line no-unused-vars
  const locationFull = formatLocation(event.venue, event.address, event.event_type);

  // Determine format chip label
  let formatLabel = 'In-person';
  if (event.event_type === 'virtual') formatLabel = 'Virtual';
  else if (event.event_type === 'hybrid') formatLabel = 'Hybrid';

  const handleRowClick = () => {
    onNavigateToDetail(event.id);
  };

  const handleEditClick = (e) => {
    e.stopPropagation();
    onNavigateToEdit(event.id);
  };

  const handleViewDetailsClick = (e) => {
    e.stopPropagation();
    onNavigateToDetail(event.id);
  };

  return (
    <div
      className="flex items-center py-3 px-4 hover:bg-slate-50 cursor-pointer"
      onClick={handleRowClick}
    >
      {/* Thumbnail */}
      <div className="flex-none">
        <div className="w-16 h-16 rounded-lg overflow-hidden mr-2 bg-slate-100">
          <ImageWithFallback
            src={event.featured_image_url}
            alt={event.title}
            className="w-full h-full"
            placeholderSrc="/event-placeholder.svg"
            emptyMessage=""
            style={{ objectFit: 'cover', width: '100%', height: '100%' }}
          />
        </div>
      </div>

      {/* Middle: Event details */}
      <div className="flex-1">
        <div className="flex items-center gap-1 mb-0.5">
          <span title={event.title} className="font-semibold leading-snug">
            {event.title}
          </span>
        </div>

        {/* Status chips */}
        <div className="flex gap-1 mb-1 flex-wrap items-center">
          <span className={`rounded-full px-2 py-0.5 text-xs font-medium h-[22px] flex items-center ${statusChipClasses[statusColor]}`}>
            {statusLabel}
          </span>
          <span className="rounded-full px-2 py-0.5 text-xs border border-slate-300 text-slate-600 h-[22px] flex items-center">
            {formatLabel}
          </span>
          {approvalProps && (
            <span
              className={`rounded-full px-2 py-0.5 text-xs font-medium h-[22px] flex items-center ${
                approvalProps.label === 'Draft'
                  ? 'bg-slate-700 text-white'
                  : approvalChipClasses[approvalProps.color]
              }`}
            >
              {approvalProps.label}
            </span>
          )}
        </div>

        {/* Meta row: date + location + attendees */}
        <div className="flex items-center gap-3 flex-wrap">
          <div className="flex items-center gap-1">
            <CalendarIcon className="w-3.5 h-3.5 text-slate-600" />
            <span className="text-slate-600 text-[0.8rem]">
              {format(startDateIST, 'EEE, MMM d')} • {format(startDateIST, 'h:mm a')}
            </span>
          </div>
          <div className="flex items-center gap-1">
            <LocationIcon className="w-3.5 h-3.5 text-slate-600" />
            <span className="text-slate-600 text-[0.8rem]">
              {locationShort}
            </span>
          </div>
          <div className="flex items-center gap-1">
            <PeopleIcon className="w-3.5 h-3.5 text-slate-400" />
            <span className="text-slate-400 text-[0.75rem]">
              {attendeesCount || 0}
            </span>
          </div>
        </div>
      </div>

      {/* Right: Actions */}
      <div className="flex items-center ml-1.5 gap-1 flex-none">
        {isAdmin && (
          <button
            type="button"
            aria-label={`Edit event ${event.title}`}
            title={`Edit event: ${event.title}`}
            className="rounded-full p-1.5 text-slate-600 hover:text-ocean-600"
            onClick={handleEditClick}
          >
            <EditIcon className="w-4 h-4" />
          </button>
        )}
        {statusLabel.toLowerCase() === 'past' && event.user_rsvp_status && (
          <button
            type="button"
            aria-label={`Give feedback for ${event.title}`}
            className="rounded-lg border border-slate-300 text-slate-700 font-medium px-1.5 min-h-[28px] text-sm"
            onClick={(e) => {
              e.stopPropagation();
              navigate(`/events/${event.id}/feedback`);
            }}
          >
            Feedback
          </button>
        )}
        <button
          type="button"
          aria-label={`View details for ${event.title}`}
          className="rounded-lg bg-ocean-600 text-white font-medium px-1.5 min-h-[28px] text-sm hover:bg-ocean-700"
          onClick={handleViewDetailsClick}
        >
          View details
        </button>
      </div>
    </div>
  );
};

export default EventRow;
