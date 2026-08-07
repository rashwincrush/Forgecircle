import React, { useState, useEffect } from 'react';
import { Box, Typography, Paper, Button, CircularProgress, Alert } from '@mui/material';
import { Calendar, dateFnsLocalizer } from 'react-big-calendar';
import { format, parse, startOfWeek, getDay } from 'date-fns';
import { enUS } from 'date-fns/locale';
import 'react-big-calendar/lib/css/react-big-calendar.css';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import logger from '../../utils/logger';
import SessionDetails from './SessionDetails';

// P2-11: Replaced moment.js with date-fns (67KB bundle savings)
const locales = { 'en-US': enUS };
const localizer = dateFnsLocalizer({
  format,
  parse,
  startOfWeek: (date) => startOfWeek(date, { locale: enUS }),
  getDay,
  locales,
});

const MentorshipCalendar = () => {
  const { user } = useAuth();
  const [events, setEvents] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [selectedSession, setSelectedSession] = useState(null);
  const [sessionHistory, setSessionHistory] = useState(null);
  const [sessionDetailsOpen, setSessionDetailsOpen] = useState(false);

  useEffect(() => {
    fetchScheduledSessions();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [user]);

  const fetchScheduledSessions = async () => {
    if (!user) return;

    setLoading(true);
    setError('');

    try {
      const { data, error } = await supabase
        .from('mentorship_requests')
        .select(`
          id,
          scheduled_start_time,
          scheduled_end_time,
          meeting_url,
          session_notes,
          status,
          mentor_id,
          mentee_id,
          mentor:profiles!mentorship_requests_mentor_id_fkey(full_name, avatar_url),
          mentee:profiles!mentorship_requests_mentee_id_fkey(full_name, avatar_url)
        `)
        .or(`mentor_id.eq.${user.id},mentee_id.eq.${user.id}`)
        .eq('status', 'accepted')
        .eq('is_video_session_scheduled', true)
        .not('scheduled_start_time', 'is', null)
        .order('scheduled_start_time', { ascending: true });

      if (error) throw error;

      const calendarEvents = (data || []).map(session => ({
        id: session.id,
        title: `Mentorship: ${session.mentor?.full_name || 'Mentor'} ↔ ${session.mentee?.full_name || 'Mentee'}`,
        start: new Date(session.scheduled_start_time),
        end: new Date(session.scheduled_end_time),
        resource: session,
      }));

      setEvents(calendarEvents);
    } catch (err) {
      logger.error('Error fetching scheduled sessions:', err);
      setError('Failed to load scheduled sessions');
    } finally {
      setLoading(false);
    }
  };

  const handleSelectEvent = async (event) => {
    const session = event.resource;
    setSelectedSession(session);

    // Fetch session history if exists
    try {
      const { data, error } = await supabase
        .from('sessions_history')
        .select('id, mentorship_request_id, session_date, duration_minutes, notes, status, created_at')
        .eq('mentorship_request_id', session.id)
        .maybeSingle();

      if (error && error.code !== 'PGRST116') throw error;

      setSessionHistory(data);
      setSessionDetailsOpen(true);
    } catch (err) {
      logger.error('Error fetching session history:', err);
      setSessionHistory(null);
      setSessionDetailsOpen(true);
    }
  };

  const handleCloseSessionDetails = () => {
    setSessionDetailsOpen(false);
    setSelectedSession(null);
    setSessionHistory(null);
    fetchScheduledSessions(); // Refresh calendar
  };

  if (loading) {
    return (
      <Box display="flex" justifyContent="center" alignItems="center" minHeight={400}>
        <CircularProgress />
      </Box>
    );
  }

  return (
    <Box sx={{ maxWidth: 1200, mx: 'auto', py: 4 }}>
      <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mb: 3 }}>
        <Typography variant="h4" sx={{ fontWeight: 'bold' }}>
          Mentorship Calendar
        </Typography>
        <Button variant="outlined" onClick={fetchScheduledSessions}>
          Refresh
        </Button>
      </Box>

      {error && (
        <Alert severity="error" sx={{ mb: 2 }}>
          {error}
        </Alert>
      )}

      <Paper sx={{ p: 2, height: 600 }}>
        {events.length === 0 ? (
          <Box display="flex" flexDirection="column" justifyContent="center" alignItems="center" height={560}>
            <Typography variant="body1" color="textSecondary">
              No scheduled sessions found
            </Typography>
            <Typography variant="caption" style={{ marginTop: '4px', color: '#6b7280', fontSize: '13px' }}>
              Schedule a session from a mentorship relationship to see it on the calendar.
            </Typography>
          </Box>
        ) : (
          <Calendar
            localizer={localizer}
            events={events}
            startAccessor="start"
            endAccessor="end"
            style={{ height: 550 }}
            onSelectEvent={handleSelectEvent}
            views={['month', 'week', 'day', 'agenda']}
            defaultView="week"
            eventPropGetter={(event) => ({
              style: {
                backgroundColor: '#475569',
                borderRadius: '4px',
                opacity: 0.8,
                border: 'none',
                color: 'white',
              },
            })}
          />
        )}
      </Paper>

      {events.length > 0 && (
        <Box sx={{ mt: 3 }}>
          <Typography variant="h6" gutterBottom>
            Upcoming Sessions
          </Typography>
          {events
            .filter(e => e.start >= new Date())
            .sort((a, b) => a.start - b.start)
            .slice(0, 5)
            .map((event) => (
              <Paper key={event.id} sx={{ p: 2, mb: 1 }}>
                <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <Box>
                    <Typography variant="subtitle1" sx={{ fontWeight: 'bold' }}>
                      {event.title}
                    </Typography>
                    <Typography variant="body2" color="textSecondary">
                      {format(event.start, 'MMMM d, yyyy h:mm a')} - {format(event.end, 'h:mm a')}
                    </Typography>
                  </Box>
                  {event.resource.meeting_url && (
                    <Button
                      variant="contained"
                      size="small"
                      onClick={() => window.open(event.resource.meeting_url, '_blank')}
                    >
                      Join Meeting
                    </Button>
                  )}
                </Box>
              </Paper>
            ))}
        </Box>
      )}

      {/* Session Details Dialog */}
      <SessionDetails
        open={sessionDetailsOpen}
        onClose={handleCloseSessionDetails}
        mentorshipRequest={selectedSession}
        sessionHistory={sessionHistory}
      />
    </Box>
  );
};

export default MentorshipCalendar;
