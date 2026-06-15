import React, { useState, useEffect, useMemo } from 'react';
import { Calendar, dateFnsLocalizer } from 'react-big-calendar';
import { useNavigate } from 'react-router-dom';
import logger from '../../utils/logger';
import format from 'date-fns/format';
import parse from 'date-fns/parse';
import startOfWeek from 'date-fns/startOfWeek';
import getDay from 'date-fns/getDay';
import enUS from 'date-fns/locale/en-US';
import 'react-big-calendar/lib/css/react-big-calendar.css';
// Calendar-specific overrides to align react-big-calendar overlay with MUI Paper look
import './EventCalendarOverrides.css';
import {
  Paper,
  Box,
  Typography,
  Button,
  Grid,
  ButtonGroup,
  IconButton,
  Tooltip,
  Collapse,
  useTheme
} from '@mui/material';
import {
  CalendarToday as CalendarIcon,
  ChevronLeft as ChevronLeftIcon,
  ChevronRight as ChevronRightIcon,
  LocationOn as LocationOnIcon,
  People as PeopleIcon,
  Public as PublicIcon,
  EventBusy as EventBusyIcon
} from '@mui/icons-material';

const locales = {
  'en-US': enUS,
};

const localizer = dateFnsLocalizer({
  format,
  parse,
  startOfWeek,
  getDay,
  locales,
});

// Defensive: validate that a value is a real Date object and not Invalid Date
const isValidDate = (d) => d instanceof Date && !isNaN(d.getTime());

// Safe format wrapper for custom calendar formatters
const safeFormat = (dateArg, fmt, fallback = '') => {
  try {
    const d = dateArg instanceof Date ? dateArg : new Date(dateArg);
    if (!isValidDate(d)) return fallback;
    return format(d, fmt);
  } catch (e) {
    return fallback;
  }
};

// Local error boundary to prevent calendar crashes from destroying the whole Events page
class CalendarErrorBoundary extends React.Component {
  constructor(props) {
    super(props);
    this.state = { hasError: false };
  }
  static getDerivedStateFromError() {
    return { hasError: true };
  }
  componentDidCatch(error, errorInfo) {
    if (process.env.NODE_ENV === 'development') {
      logger.error('EventCalendar render error:', error, errorInfo);
    }
  }
  render() {
    if (this.state.hasError) {
      return (
        <Box sx={{ p: 4, textAlign: 'center' }} role="alert" aria-live="assertive">
          <EventBusyIcon sx={{ fontSize: 48, color: 'text.disabled', mb: 2 }} />
          <Typography variant="h6" color="text.secondary" gutterBottom>
            Calendar view is temporarily unavailable
          </Typography>
          <Typography variant="body2" color="text.secondary" sx={{ mb: 2 }}>
            We encountered an issue loading the calendar. Please try the list or grid view, or refresh the page.
          </Typography>
          <Button
            variant="outlined"
            size="small"
            onClick={() => this.setState({ hasError: false })}
            aria-label="Retry loading calendar"
          >
            Retry
          </Button>
        </Box>
      );
    }
    return this.props.children;
  }
}

const EventCalendar = ({ events, activeCategory = 'all', onCategoryChange }) => {
  const navigate = useNavigate();
  const theme = useTheme();
  const [filteredEvents, setFilteredEvents] = useState([]);
  const [date, setDate] = useState(new Date());
  const [view, setView] = useState('month');
  const [legendOpen, setLegendOpen] = useState(false);

  // Defensively normalize and filter out any events with invalid dates
  const safeEvents = useMemo(() => {
    const base = Array.isArray(events) ? events : [];
    const valid = [];
    base.forEach((ev, idx) => {
      const start = ev?.start instanceof Date ? ev.start : new Date(ev?.start);
      const endRaw = ev?.end instanceof Date ? ev.end : (ev?.end ? new Date(ev.end) : null);
      let end = endRaw;

      // If end is missing or invalid, default to start + 1 hour
      if (!isValidDate(end)) {
        end = isValidDate(start) ? new Date(start.getTime() + 60 * 60 * 1000) : null;
      }

      if (!isValidDate(start)) {
        if (process.env.NODE_ENV === 'development') {
          logger.warn('Skipping calendar event with invalid start date:', { id: ev?.id, title: ev?.title, start: ev?.start });
        }
        return;
      }

      // Ensure end is not before start
      if (end < start) {
        end = new Date(start.getTime() + 60 * 60 * 1000);
      }

      valid.push({
        ...ev,
        start,
        end,
        resource: ev?.resource || {},
      });
    });
    return valid;
  }, [events]);

  const eventTypeColors = {
    workshop: theme.palette.success.main,
    conference: theme.palette.primary.main,
    networking: theme.palette.secondary.main,
    seminar: theme.palette.warning.main,
    webinar: theme.palette.info.main,
    social: theme.palette.error.main,
    other: theme.palette.grey[500],
  };

  const categories = [
    { label: 'All', value: 'all', color: theme.palette.grey[700] },
    { label: 'Virtual', value: 'virtual', color: theme.palette.info.dark },
    { label: 'In-Person', value: 'in-person', color: theme.palette.success.dark },
    ...Object.keys(eventTypeColors).map(type => ({
      label: type.charAt(0).toUpperCase() + type.slice(1),
      value: type,
      color: eventTypeColors[type],
    })),
  ];

  // Filter events based on active category from parent (EventsList)
  useEffect(() => {
    if (activeCategory === 'all') {
      setFilteredEvents(safeEvents);
    } else if (activeCategory === 'virtual' || activeCategory === 'in-person') {
      setFilteredEvents(safeEvents.filter(e => e.resource?.type === activeCategory));
    } else {
      setFilteredEvents(safeEvents.filter(e => e.resource?.category === activeCategory));
    }
  }, [safeEvents, activeCategory]);

  // eslint-disable-next-line no-unused-vars
  const handleNavigate = (newDate) => {
    setDate(newDate);
  };

  const handleView = (newView) => {
    setView(newView);
  };

  const handleSelectEvent = (event) => {
    const targetId = event?.id || event?.resource?.id;
    if (targetId) navigate(`/events/${targetId}`);
  };

  // Custom styling for events based on their category
  const eventStyleGetter = (event) => {
    let backgroundColor = theme.palette.primary.main; // Default color

    const category = categories.find(c => c.value === event?.resource?.category);
    if (category) {
      backgroundColor = category.color;
    }

    return {
      style: {
        backgroundColor,
        borderRadius: '4px',
        opacity: 0.8,
        color: 'white',
        border: '0px',
        display: 'block',
        transition: 'all 0.2s ease',
      }
    };
  };

  // Custom event component
  const EventComponent = ({ event }) => {
    const location = event?.resource?.location || 'Location not specified';
    const isVirtual = event?.resource?.type === 'virtual';
    return (
      <Tooltip title={`${event?.title || 'Event'} - ${location}`} arrow>
        <Box sx={{ p: 0.5, overflow: 'hidden', minWidth: 0 }}>
          <Typography
            variant="caption"
            title={event?.title}
            sx={{ fontWeight: 'bold', display: 'block', whiteSpace: 'nowrap', textOverflow: 'ellipsis', overflow: 'hidden', fontSize: '0.7rem' }}
          >
            {event?.title}
          </Typography>
          <Typography variant="caption" sx={{ display: 'flex', alignItems: 'center', fontSize: '0.65rem' }}>
            {isVirtual ?
              <PublicIcon fontSize="inherit" sx={{ mr: 0.5, flexShrink: 0 }} /> :
              <LocationOnIcon fontSize="inherit" sx={{ mr: 0.5, flexShrink: 0 }} />}
            <span
              title={location}
              style={{ whiteSpace: 'nowrap', textOverflow: 'ellipsis', overflow: 'hidden' }}
            >
              {location}
            </span>
          </Typography>
        </Box>
      </Tooltip>
    );
  };

  // Handle navigation errors by wrapping the default navigation with error handling
  const handleSafeNavigate = (action) => {
    try {
      if (action === 'PREV') {
        const newDate = new Date(date);
        if (view === 'month') {
          newDate.setMonth(date.getMonth() - 1);
        } else if (view === 'week') {
          newDate.setDate(date.getDate() - 7);
        } else if (view === 'day') {
          newDate.setDate(date.getDate() - 1);
        }
        setDate(newDate);
      } else if (action === 'NEXT') {
        const newDate = new Date(date);
        if (view === 'month') {
          newDate.setMonth(date.getMonth() + 1);
        } else if (view === 'week') {
          newDate.setDate(date.getDate() + 7);
        } else if (view === 'day') {
          newDate.setDate(date.getDate() + 1);
        }
        setDate(newDate);
      } else if (action === 'TODAY') {
        setDate(new Date());
      }
    } catch (e) {
      logger.error('Error in calendar navigation:', e);
      setDate(new Date());
    }
  };

  // Custom toolbar component with improved responsiveness
  const CustomToolbar = ({ label, onView, view }) => (
    <Box role="toolbar" aria-label="Calendar toolbar" sx={{
      display: 'flex',
      flexDirection: { xs: 'column', md: 'row' },
      justifyContent: 'space-between',
      alignItems: { xs: 'flex-start', md: 'center' },
      mb: 2,
      gap: 2,
      position: 'relative',
      zIndex: 1
    }}>
      <Box sx={{
        display: 'flex',
        flexDirection: { xs: 'column', sm: 'row' },
        alignItems: { xs: 'flex-start', sm: 'center' },
        gap: 1,
        width: { xs: '100%', md: 'auto' }
      }}>
        <Typography variant="h6" component="span" sx={{ mb: { xs: 1, sm: 0 }}}>
          {label}
        </Typography>
        <ButtonGroup
          size="small"
          variant="outlined"
          role="group"
          aria-label="Calendar navigation"
          sx={{
            ml: { sm: 2 },
            width: { xs: '100%', sm: 'auto' }
          }}
        >
          <Tooltip title="Previous">
            <IconButton onClick={() => handleSafeNavigate('PREV')} aria-label="Previous month">
              <ChevronLeftIcon />
            </IconButton>
          </Tooltip>
          <Button
            onClick={() => handleSafeNavigate('TODAY')}
            sx={{
              px: 2,
              flexGrow: { xs: 1, sm: 0 }
            }}
          >
            Today
          </Button>
          <Tooltip title="Next">
            <IconButton onClick={() => handleSafeNavigate('NEXT')} aria-label="Next month">
              <ChevronRightIcon />
            </IconButton>
          </Tooltip>
        </ButtonGroup>
      </Box>

      <Box sx={{
        width: { xs: '100%', md: 'auto' },
        overflowX: { xs: 'auto', md: 'visible' },
        pb: { xs: 1, md: 0 }
      }}>
        <ButtonGroup
          size="small"
          variant="outlined"
          role="group"
          aria-label="Change calendar view"
          sx={{
            width: { xs: '100%', sm: 'auto' },
            '& .MuiButton-root': {
              flex: { xs: 1, sm: 'inherit' }
            }
          }}
        >
          {['month', 'week', 'day'].map(viewName => (
            <Button
              key={viewName}
              onClick={() => onView(viewName)}
              variant={view === viewName ? 'contained' : 'outlined'}
              color={view === viewName ? 'primary' : 'inherit'}
              aria-label={`${viewName} view`}
              aria-pressed={view === viewName}
            >
              {viewName.charAt(0).toUpperCase() + viewName.slice(1)}
            </Button>
          ))}
        </ButtonGroup>
      </Box>
    </Box>
  );

  // Empty state when no valid calendar events exist
  if (filteredEvents.length === 0) {
    return (
      <Paper
        elevation={0}
        sx={{
          p: { xs: 1.5, md: 2 },
          border: '1px solid',
          borderColor: 'divider',
          borderRadius: 2,
        }}
      >
        <Box sx={{ p: 4, textAlign: 'center' }} role="status" aria-live="polite">
          <CalendarIcon sx={{ fontSize: 48, color: 'text.disabled', mb: 2 }} />
          <Typography variant="h6" color="text.secondary" gutterBottom>
            No calendar events
          </Typography>
          <Typography variant="body2" color="text.secondary" sx={{ mb: 2 }}>
            {safeEvents.length === 0
              ? 'There are no events with valid dates to display on the calendar.'
              : 'No events match the selected category filter.'}
          </Typography>
          {safeEvents.length > 0 && onCategoryChange && (
            <Button
              size="small"
              variant="outlined"
              onClick={() => onCategoryChange('all')}
              aria-label="Clear category filter"
            >
              Clear filter
            </Button>
          )}
        </Box>
      </Paper>
    );
  }

  return (
    <Paper
      elevation={0}
      sx={{
        p: { xs: 1.5, md: 2 },
        border: '1px solid',
        borderColor: 'divider',
        borderRadius: 2,
      }}
    >
      <CalendarErrorBoundary>
        <Box sx={{ position: 'relative', pointerEvents: 'auto' }}>
          <Calendar
              localizer={localizer}
              events={filteredEvents}
              startAccessor="start"
              endAccessor="end"
              style={{
                height: 'clamp(420px, 80vh, 720px)',
              }}
              date={date}
              view={view}
              views={['month','week','day']}
              onNavigate={date => setDate(date)}
              onView={handleView}
              onDoubleClickEvent={handleSelectEvent}
              eventPropGetter={eventStyleGetter}
              components={{
                event: EventComponent,
                toolbar: CustomToolbar
              }}
              onSelectEvent={handleSelectEvent}
              popup
              formats={{
                timeGutterFormat: 'HH:mm',
                eventTimeRangeFormat: ({start, end}) => {
                  return `${safeFormat(start, 'HH:mm', '--:--')} - ${safeFormat(end, 'HH:mm', '--:--')}`;
                },
                dayHeaderFormat: (date) => {
                  const isMobile = typeof window !== 'undefined' && window.innerWidth < 600;
                  return safeFormat(date, isMobile ? 'MMM d' : 'EEEE, MMMM d', '');
                }
              }}
              messages={{
                today: 'Today',
                previous: 'Back',
                next: 'Next',
                month: 'Month',
                week: 'Week',
                day: 'Day',
                date: 'Date',
                time: 'Time',
                event: 'Event',
                noEventsInRange: 'No events in this range.'
              }}
          />
        </Box>
      </CalendarErrorBoundary>

      {/* Compact stats row below calendar */}
      <Box sx={{ mt: 2 }}>
        <Grid container spacing={2}>
          <Grid item xs={12} md={4}>
            <Box sx={{ p: 1.5, borderRadius: 2, textAlign: 'center' }}>
              <CalendarIcon sx={{ fontSize: 32, color: 'primary.main', mb: 0.5 }} />
              <Typography variant="h5" color="primary.main">{filteredEvents.length}</Typography>
              <Typography variant="body2" color="text.secondary">Total Events</Typography>
            </Box>
          </Grid>
          <Grid item xs={12} md={4}>
            <Box sx={{ p: 1.5, borderRadius: 2, textAlign: 'center' }}>
              <PeopleIcon sx={{ fontSize: 32, color: 'success.main', mb: 0.5 }} />
              <Typography variant="h5" color="success.main">
                {filteredEvents.reduce((sum, event) => sum + (event.resource?.attendees || 0), 0)}
              </Typography>
              <Typography variant="body2" color="text.secondary">Total Attendees</Typography>
            </Box>
          </Grid>
          <Grid item xs={12} md={4}>
            <Box sx={{ p: 1.5, borderRadius: 2, textAlign: 'center' }}>
              <PublicIcon sx={{ fontSize: 32, color: 'info.main', mb: 0.5 }} />
              <Typography variant="h5" color="info.main">
                {filteredEvents.filter(e => e.resource?.type === 'virtual').length}
              </Typography>
              <Typography variant="body2" color="text.secondary">Virtual Events</Typography>
            </Box>
          </Grid>
        </Grid>
      </Box>

      {/* Collapsible legend for category colors */}
      <Box sx={{ mt: 1.5 }}>
        <Button
          size="small"
          variant="text"
          color="primary"
          onClick={() => setLegendOpen((open) => !open)}
          aria-expanded={legendOpen}
          aria-controls="calendar-category-legend"
        >
          {legendOpen ? 'Hide category legend ▲' : 'Show category legend ▼'}
        </Button>
        <Collapse in={legendOpen} timeout="auto" unmountOnExit>
          <Box sx={{ mt: 1.5 }} id="calendar-category-legend">
            <Grid container spacing={2}>
              {categories.filter(c => c.value !== 'all').map((category) => (
                <Grid item xs={6} sm={4} md={3} lg={2} key={category.value}>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                    <Box sx={{ width: 16, height: 16, borderRadius: 1, bgcolor: category.color }} />
                    <Typography variant="body2">{category.label}</Typography>
                  </Box>
                </Grid>
              ))}
            </Grid>
          </Box>
        </Collapse>
      </Box>
    </Paper>
  );
};

export default EventCalendar;
