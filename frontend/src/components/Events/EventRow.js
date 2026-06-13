import React from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  Box,
  ListItem,
  ListItemAvatar,
  ListItemText,
  Typography,
  Chip,
  Button,
  IconButton,
  Tooltip
} from '@mui/material';
import {
  CalendarToday as CalendarIcon,
  LocationOn as LocationIcon,
  People as PeopleIcon,
  Edit as EditIcon,
  CheckCircle as CheckCircleIcon
} from '@mui/icons-material';
import ImageWithFallback from '../common/ImageWithFallback';
import { parseISO, format } from 'date-fns';
import { utcToZonedTime } from 'date-fns-tz';
import { computeEventTimelineFlags } from '../../utils/eventsStatus';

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
  const approvalProps = isAdmin ? getApprovalChipProps(event.approval_status, event.is_published) : null;
  
  // Format date/time in IST
  const istZone = 'Asia/Kolkata';
  const startDateIST = utcToZonedTime(parseISO(event.start_date), istZone);
  
  const locationShort = formatLocationShort(event.venue, event.address, event.event_type);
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
    <ListItem
      alignItems="center"
      sx={{
        py: 1.5,
        px: 2,
        cursor: 'pointer',
        '&:hover': { bgcolor: 'action.hover' }
      }}
      onClick={handleRowClick}
    >
      {/* Thumbnail */}
      <ListItemAvatar>
        <Box
          sx={{
            width: 64,
            height: 64,
            borderRadius: 1.5,
            overflow: 'hidden',
            mr: 2,
            flexShrink: 0,
            bgcolor: 'grey.100'
          }}
        >
          <ImageWithFallback
            src={event.featured_image_url}
            alt={event.title}
            className="w-full h-full"
            placeholderSrc="/event-placeholder.svg"
            emptyMessage=""
            style={{ objectFit: 'cover', width: '100%', height: '100%' }}
          />
        </Box>
      </ListItemAvatar>

      {/* Middle: Event details */}
      <ListItemText
        primary={
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 0.5 }}>
            <Typography variant="subtitle1" component="span" title={event.title} sx={{ fontWeight: 600, lineHeight: 1.3 }}>
              {event.title}
            </Typography>
          </Box>
        }
        secondary={
          <React.Fragment>
            {/* Status chips */}
            <Box sx={{ display: 'flex', gap: 0.75, mb: 0.75, flexWrap: 'wrap', alignItems: 'center' }}>
              <Chip
                label={statusLabel}
                color={statusColor}
                size="small"
                sx={{ fontSize: '0.7rem', fontWeight: 500, height: 22 }}
              />
              <Chip
                label={formatLabel}
                variant="outlined"
                size="small"
                sx={{ fontSize: '0.7rem', borderColor: 'grey.300', color: 'text.secondary', height: 22 }}
              />
              {isAdmin && approvalProps && (
                <Chip
                  label={approvalProps.label}
                  color={approvalProps.color}
                  size="small"
                  sx={{
                    fontSize: '0.7rem',
                    fontWeight: 500,
                    height: 22,
                    bgcolor: approvalProps.label === 'Draft' ? 'warning.dark' : undefined,
                    color: approvalProps.label === 'Draft' ? 'white' : undefined,
                  }}
                />
              )}
            </Box>

            {/* Meta row: date + location + attendees */}
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5, flexWrap: 'wrap' }}>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                <CalendarIcon fontSize="small" sx={{ color: 'text.secondary', fontSize: 14 }} />
                <Typography component="span" variant="body2" color="text.secondary" sx={{ fontSize: '0.8rem' }}>
                  {format(startDateIST, 'EEE, MMM d')} • {format(startDateIST, 'h:mm a')}
                </Typography>
              </Box>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                <LocationIcon fontSize="small" sx={{ color: 'text.secondary', fontSize: 14 }} />
                <Typography component="span" variant="body2" color="text.secondary" sx={{ fontSize: '0.8rem' }}>
                  {locationShort}
                </Typography>
              </Box>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.5 }}>
                <PeopleIcon fontSize="small" sx={{ color: 'text.disabled', fontSize: 14 }} />
                <Typography variant="caption" color="text.disabled" sx={{ fontSize: '0.75rem' }}>
                  {attendeesCount || 0}
                </Typography>
              </Box>
            </Box>
          </React.Fragment>
        }
      />

      {/* Right: Actions */}
      <Box sx={{ display: 'flex', alignItems: 'center', ml: 1.5, gap: 0.5, flexShrink: 0 }}>
        {isAdmin && (
          <Tooltip title={`Edit event: ${event.title}`} arrow>
            <IconButton
              size="small"
              aria-label={`Edit event ${event.title}`}
              sx={{ color: 'text.secondary', '&:hover': { color: 'primary.main' } }}
              onClick={handleEditClick}
            >
              <EditIcon fontSize="small" />
            </IconButton>
          </Tooltip>
        )}
        {statusLabel.toLowerCase() === 'past' && event.user_rsvp_status && (
          <Button
            variant="outlined"
            size="small"
            color="secondary"
            aria-label={`Give feedback for ${event.title}`}
            sx={{ textTransform: 'none', fontWeight: 500, minHeight: 28, px: 1.5 }}
            onClick={(e) => {
              e.stopPropagation();
              navigate(`/events/${event.id}/feedback`);
            }}
          >
            Feedback
          </Button>
        )}
        <Button
          variant="contained"
          size="small"
          color="primary"
          aria-label={`View details for ${event.title}`}
          sx={{ textTransform: 'none', fontWeight: 500, minHeight: 28, px: 1.5 }}
          onClick={handleViewDetailsClick}
        >
          View details
        </Button>
      </Box>
    </ListItem>
  );
};

export default EventRow;
