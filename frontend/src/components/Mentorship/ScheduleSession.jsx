import React, { useState } from 'react';
import {
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  Button,
  TextField,
  Box,
  Typography,
  Alert,
  CircularProgress,
  MenuItem,
  Select,
  InputLabel,
  FormControl,
  Chip,
} from '@mui/material';
import { DateTimePicker } from '@mui/x-date-pickers/DateTimePicker';
import { LocalizationProvider } from '@mui/x-date-pickers/LocalizationProvider';
import { AdapterDateFns } from '@mui/x-date-pickers/AdapterDateFns';
import { scheduleMentorshipSession, checkSchedulingConflicts } from '../../api/mentorshipApi';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlags } from '../../hooks/usePayments';
import logger from '../../utils/logger';
import { sendMentorshipSessionScheduledEmail } from '../../utils/emailService';

const TIMEZONES = [
  'Asia/Kolkata',
  'America/New_York',
  'America/Los_Angeles',
  'Europe/London',
  'Asia/Singapore',
  'Asia/Dubai',
  'Australia/Sydney',
];

const DURATION_OPTIONS = [
  { value: 15, label: '15 minutes' },
  { value: 30, label: '30 minutes' },
  { value: 45, label: '45 minutes' },
  { value: 60, label: '1 hour' },
  { value: 90, label: '1.5 hours' },
  { value: 120, label: '2 hours' },
];

const ScheduleSession = ({ open, onClose, mentorshipRequest, onSuccess }) => {
  const { user } = useAuth();
  const { data: featureFlags } = useFeatureFlags();
  const mentorshipSchedulingEnabled = featureFlags?.mentorship_scheduling === true;
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const [conflict, setConflict] = useState(null);

  const [formData, setFormData] = useState({
    startTime: null,
    endTime: null,
    timezone: 'Asia/Kolkata',
    durationMinutes: 30,
    meetingUrl: '',
    sessionNotes: '',
  });

  const handleTimeChange = (field) => (value) => {
    setFormData((prev) => {
      const updated = { ...prev, [field]: value };

      // Auto-calculate end time when start time changes
      if (field === 'startTime' && value) {
        const endTime = new Date(value.getTime() + updated.durationMinutes * 60000);
        updated.endTime = endTime;
      }

      return updated;
    });

    // Clear conflict when times change
    setConflict(null);
  };

  const handleDurationChange = (e) => {
    const durationMinutes = parseInt(e.target.value);
    setFormData((prev) => {
      const updated = { ...prev, durationMinutes };

      // Recalculate end time if start time is set
      if (prev.startTime) {
        updated.endTime = new Date(prev.startTime.getTime() + durationMinutes * 60000);
      }

      return updated;
    });
  };

  const checkConflicts = async () => {
    if (!formData.startTime || !formData.endTime || !user) return;

    try {
      const conflicts = await checkSchedulingConflicts(
        user.id,
        formData.startTime.toISOString(),
        formData.endTime.toISOString()
      );

      if (conflicts && conflicts.length > 0) {
        setConflict({
          count: conflicts.length,
          conflicts,
        });
      } else {
        setConflict(null);
      }
    } catch (err) {
      logger.error('Error checking conflicts:', err);
    }
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setLoading(true);
    setError('');

    try {
      // Validate required fields
      if (!formData.startTime || !formData.endTime) {
        setError('Please select start and end times');
        setLoading(false);
        return;
      }

      if (formData.endTime <= formData.startTime) {
        setError('End time must be after start time');
        setLoading(false);
        return;
      }

      // Check for conflicts
      await checkConflicts();

      if (conflict && conflict.count > 0) {
        setError(`You have ${conflict.count} conflicting session(s) during this time. Please choose a different time.`);
        setLoading(false);
        return;
      }

      // Schedule the session
      await scheduleMentorshipSession(
        mentorshipRequest.id,
        formData.startTime.toISOString(),
        formData.endTime.toISOString(),
        formData.timezone,
        formData.meetingUrl || null,
        formData.sessionNotes || null,
        formData.durationMinutes
      );

      // Send email notifications to both mentor and mentee
      try {
        await sendMentorshipSessionScheduledEmail({
          mentor_email: mentorshipRequest.mentor?.email,
          mentor_name: mentorshipRequest.mentor?.full_name || 'Mentor',
          mentee_email: mentorshipRequest.mentee?.email,
          mentee_name: mentorshipRequest.mentee?.full_name || 'Mentee',
          scheduled_start_time: formData.startTime.toISOString(),
          scheduled_end_time: formData.endTime.toISOString(),
          meeting_url: formData.meetingUrl,
          session_notes: formData.sessionNotes,
        });
      } catch (emailErr) {
        logger.warn('Failed to send session scheduled email:', emailErr);
        // Don't fail the scheduling if email fails
      }

      onSuccess();
      onClose();

      // Reset form
      setFormData({
        startTime: null,
        endTime: null,
        timezone: 'Asia/Kolkata',
        durationMinutes: 30,
        meetingUrl: '',
        sessionNotes: '',
      });
    } catch (err) {
      logger.error('Error scheduling session:', err);
      setError(err.message || 'Failed to schedule session. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  const handleClose = () => {
    setError('');
    setConflict(null);
    onClose();
  };

  if (!mentorshipSchedulingEnabled) {
    return (
      <Dialog open={open} onClose={handleClose} maxWidth="sm" fullWidth>
        <DialogTitle>Feature Unavailable</DialogTitle>
        <DialogContent>
          <Alert severity="info" sx={{ mt: 2 }}>
            Session scheduling is not enabled on your current plan.
          </Alert>
        </DialogContent>
        <DialogActions>
          <Button onClick={handleClose}>Close</Button>
        </DialogActions>
      </Dialog>
    );
  }

  return (
    <Dialog open={open} onClose={handleClose} maxWidth="sm" fullWidth>
      <DialogTitle>Schedule Mentorship Session</DialogTitle>
      <DialogContent>
        <Box component="form" sx={{ mt: 2 }}>
          <Typography variant="subtitle2" gutterBottom>
            Mentor: {mentorshipRequest?.mentor?.full_name || 'Mentor'}
          </Typography>
          <Typography variant="subtitle2" gutterBottom sx={{ mb: 2 }}>
            Mentee: {mentorshipRequest?.mentee?.full_name || 'Mentee'}
          </Typography>

          <LocalizationProvider dateAdapter={AdapterDateFns}>
            <DateTimePicker
              label="Start Time"
              value={formData.startTime}
              onChange={handleTimeChange('startTime')}
              onAccept={checkConflicts}
              slotProps={{ textField: { fullWidth: true, sx: { mb: 2 } } } }
            />

            <DateTimePicker
              label="End Time"
              value={formData.endTime}
              onChange={handleTimeChange('endTime')}
              onAccept={checkConflicts}
              slotProps={{ textField: { fullWidth: true, sx: { mb: 2 } } } }
              disabled={!formData.startTime}
            />
          </LocalizationProvider>

          <FormControl fullWidth sx={{ mb: 2 }}>
            <InputLabel>Timezone</InputLabel>
            <Select
              value={formData.timezone}
              label="Timezone"
              onChange={(e) => setFormData({ ...formData, timezone: e.target.value })}
            >
              {TIMEZONES.map((tz) => (
                <MenuItem key={tz} value={tz}>
                  {tz}
                </MenuItem>
              ))}
            </Select>
          </FormControl>

          <FormControl fullWidth sx={{ mb: 2 }}>
            <InputLabel>Duration</InputLabel>
            <Select
              value={formData.durationMinutes}
              label="Duration"
              onChange={handleDurationChange}
            >
              {DURATION_OPTIONS.map((option) => (
                <MenuItem key={option.value} value={option.value}>
                  {option.label}
                </MenuItem>
              ))}
            </Select>
          </FormControl>

          <TextField
            fullWidth
            label="Meeting Link (Optional)"
            placeholder="https://meet.google.com/xxx-xxxx-xxx"
            value={formData.meetingUrl}
            onChange={(e) => setFormData({ ...formData, meetingUrl: e.target.value })}
            sx={{ mb: 2 }}
            helperText="Leave blank to add later. Supports Google Meet, Zoom, Teams, etc."
          />

          <TextField
            fullWidth
            label="Session Notes (Optional)"
            placeholder="Topics to discuss, preparation materials, etc."
            value={formData.sessionNotes}
            onChange={(e) => setFormData({ ...formData, sessionNotes: e.target.value })}
            multiline
            rows={3}
            sx={{ mb: 2 }}
          />

          {conflict && conflict.count > 0 && (
            <Alert severity="warning" sx={{ mb: 2 }}>
              You have {conflict.count} conflicting session(s) during this time.
            </Alert>
          )}

          {error && (
            <Alert severity="error" sx={{ mb: 2 }}>
              {error}
            </Alert>
          )}
        </Box>
      </DialogContent>
      <DialogActions>
        <Button onClick={handleClose} disabled={loading}>
          Cancel
        </Button>
        <Button
          onClick={handleSubmit}
          variant="contained"
          disabled={loading || !formData.startTime || !formData.endTime}
        >
          {loading ? <CircularProgress size={24} /> : 'Schedule Session'}
        </Button>
      </DialogActions>
    </Dialog>
  );
};

export default ScheduleSession;
