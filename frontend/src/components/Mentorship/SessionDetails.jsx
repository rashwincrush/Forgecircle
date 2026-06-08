import React, { useState, useEffect } from 'react';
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
  Chip,
  Divider,
  Rating,
  IconButton,
  Tooltip,
} from '@mui/material';
import {
  ContentCopy as CopyIcon,
  CalendarToday as CalendarIcon,
  AccessTime as TimeIcon,
  Link as LinkIcon,
  CheckCircle as CheckIcon,
  Cancel as CancelIcon,
} from '@mui/icons-material';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';

const SessionDetails = ({ open, onClose, mentorshipRequest, sessionHistory }) => {
  const { user } = useAuth();
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const [savingFeedback, setSavingFeedback] = useState(false);
  
  const [feedback, setFeedback] = useState({
    mentorFeedback: '',
    mentorRating: 5,
    mentorTopics: '',
    menteeFeedback: '',
    menteeRating: 5,
    menteeTopics: '',
  });
  
  const [completedSession, setCompletedSession] = useState(null);
  const [isCompleting, setIsCompleting] = useState(false);

  useEffect(() => {
    if (sessionHistory) {
      setCompletedSession(sessionHistory);
      setFeedback({
        mentorFeedback: sessionHistory.mentor_feedback || '',
        mentorRating: sessionHistory.mentor_rating || 5,
        mentorTopics: (sessionHistory.mentor_feedback_topics || []).join(', '),
        menteeFeedback: sessionHistory.mentee_feedback || '',
        menteeRating: sessionHistory.mentee_rating || 5,
        menteeTopics: (sessionHistory.mentee_feedback_topics || []).join(', '),
      });
    }
  }, [sessionHistory]);

  const handleCopyLink = () => {
    const link = mentorshipRequest?.meeting_url || completedSession?.meeting_url;
    if (link) {
      navigator.clipboard.writeText(link);
      toast.success('Meeting link copied to clipboard');
    }
  };

  const handleJoinMeeting = () => {
    const link = mentorshipRequest?.meeting_url || completedSession?.meeting_url;
    if (link) {
      window.open(link, '_blank');
    }
  };

  const handleCompleteSession = async () => {
    if (!mentorshipRequest?.id) return;
    
    setIsCompleting(true);
    setError('');
    
    try {
      const { data, error } = await supabase.rpc('create_session_history_from_request', {
        p_mentorship_request_id: mentorshipRequest.id,
        p_session_status: 'completed',
      });

      if (error) throw error;

      setCompletedSession({ id: data });
      toast.success('Session marked as completed');
      
      // Refresh the session history
      if (onClose) onClose();
    } catch (err) {
      logger.error('Error completing session:', err);
      setError(err.message || 'Failed to complete session');
    } finally {
      setIsCompleting(false);
    }
  };

  const handleSaveFeedback = async () => {
    if (!completedSession?.id) return;
    
    setSavingFeedback(true);
    setError('');
    
    try {
      const isMentor = user?.id === mentorshipRequest?.mentor_id;
      
      const { data, error } = await supabase.rpc('update_session_feedback', {
        p_session_history_id: completedSession.id,
        p_mentor_feedback: isMentor ? feedback.mentorFeedback : null,
        p_mentor_rating: isMentor ? feedback.mentorRating : null,
        p_mentor_feedback_topics: isMentor ? feedback.mentorTopics.split(',').map(t => t.trim()).filter(Boolean) : null,
        p_mentee_feedback: !isMentor ? feedback.menteeFeedback : null,
        p_mentee_rating: !isMentor ? feedback.menteeRating : null,
        p_mentee_feedback_topics: !isMentor ? feedback.menteeTopics.split(',').map(t => t.trim()).filter(Boolean) : null,
      });

      if (error) throw error;

      toast.success('Feedback saved successfully');
      
      // Update local state
      setCompletedSession(prev => ({
        ...prev,
        mentor_feedback: isMentor ? feedback.mentorFeedback : prev.mentor_feedback,
        mentor_rating: isMentor ? feedback.mentorRating : prev.mentor_rating,
        mentor_feedback_topics: isMentor ? feedback.mentorTopics.split(',').map(t => t.trim()).filter(Boolean) : prev.mentor_feedback_topics,
        mentee_feedback: !isMentor ? feedback.menteeFeedback : prev.mentee_feedback,
        mentee_rating: !isMentor ? feedback.menteeRating : prev.mentee_rating,
        mentee_feedback_topics: !isMentor ? feedback.menteeTopics.split(',').map(t => t.trim()).filter(Boolean) : prev.mentee_feedback_topics,
      }));
    } catch (err) {
      logger.error('Error saving feedback:', err);
      setError(err.message || 'Failed to save feedback');
    } finally {
      setSavingFeedback(false);
    }
  };

  const formatDateTime = (dateTime) => {
    if (!dateTime) return 'Not scheduled';
    return new Date(dateTime).toLocaleString('en-US', {
      weekday: 'short',
      year: 'numeric',
      month: 'short',
      day: 'numeric',
      hour: '2-digit',
      minute: '2-digit',
      timeZoneName: 'short',
    });
  };

  const isMentor = user?.id === mentorshipRequest?.mentor_id;
  const isMentee = user?.id === mentorshipRequest?.mentee_id;
  const meetingUrl = mentorshipRequest?.meeting_url || completedSession?.meeting_url;
  const isCompleted = !!completedSession;

  return (
    <Dialog open={open} onClose={onClose} maxWidth="md" fullWidth>
      <DialogTitle>
        <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
          <Typography variant="h6">Session Details</Typography>
          {isCompleted && (
            <Chip 
              icon={<CheckIcon />} 
              label="Completed" 
              color="success" 
              size="small" 
            />
          )}
        </Box>
      </DialogTitle>
      <DialogContent>
        <Box sx={{ mt: 2 }}>
          {/* Session Info */}
          <Box sx={{ mb: 3 }}>
            <Typography variant="subtitle1" sx={{ fontWeight: 'bold', mb: 2 }}>
              Session Information
            </Typography>
            
            <Box sx={{ display: 'flex', alignItems: 'center', mb: 1 }}>
              <CalendarIcon sx={{ mr: 1, fontSize: 20, color: 'text.secondary' }} />
              <Typography variant="body2" color="textSecondary">
                {formatDateTime(mentorshipRequest?.scheduled_start_time)}
              </Typography>
            </Box>
            
            <Box sx={{ display: 'flex', alignItems: 'center', mb: 1 }}>
              <TimeIcon sx={{ mr: 1, fontSize: 20, color: 'text.secondary' }} />
              <Typography variant="body2" color="textSecondary">
                Duration: {mentorshipRequest?.duration_minutes || 30} minutes
              </Typography>
            </Box>
            
            <Box sx={{ display: 'flex', alignItems: 'center', mb: 2 }}>
              <Typography variant="body2" color="textSecondary">
                Mentor: {mentorshipRequest?.mentor?.full_name || 'Mentor'}
              </Typography>
              <Typography variant="body2" color="textSecondary" sx={{ mx: 1 }}>
                ↔
              </Typography>
              <Typography variant="body2" color="textSecondary">
                Mentee: {mentorshipRequest?.mentee?.full_name || 'Mentee'}
              </Typography>
            </Box>
          </Box>

          <Divider sx={{ mb: 3 }} />

          {/* Meeting Link */}
          <Box sx={{ mb: 3 }}>
            <Typography variant="subtitle1" sx={{ fontWeight: 'bold', mb: 2 }}>
              Meeting Link
            </Typography>
            
            {meetingUrl ? (
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                <TextField
                  fullWidth
                  value={meetingUrl}
                  InputProps={{
                    readOnly: true,
                    endAdornment: (
                      <Tooltip title="Copy link">
                        <IconButton onClick={handleCopyLink} size="small">
                          <CopyIcon />
                        </IconButton>
                      </Tooltip>
                    ),
                  }}
                  size="small"
                />
                <Button
                  variant="contained"
                  startIcon={<LinkIcon />}
                  onClick={handleJoinMeeting}
                >
                  Join
                </Button>
              </Box>
            ) : (
              <Alert severity="info">
                No meeting link added yet. Mentor or mentee can add the link.
              </Alert>
            )}
          </Box>

          <Divider sx={{ mb: 3 }} />

          {/* Session Notes */}
          {mentorshipRequest?.session_notes && (
            <Box sx={{ mb: 3 }}>
              <Typography variant="subtitle1" sx={{ fontWeight: 'bold', mb: 2 }}>
                Session Notes
              </Typography>
              <Typography variant="body2" color="textSecondary">
                {mentorshipRequest.session_notes}
              </Typography>
            </Box>
          )}

          {/* Complete Session Button */}
          {!isCompleted && (isMentor || isMentee) && (
            <Box sx={{ mb: 3 }}>
              <Button
                variant="contained"
                color="success"
                startIcon={isCompleting ? <CircularProgress size={20} /> : <CheckIcon />}
                onClick={handleCompleteSession}
                disabled={isCompleting}
                fullWidth
              >
                {isCompleting ? 'Marking as Complete...' : 'Mark Session as Complete'}
              </Button>
            </Box>
          )}

          {/* Feedback Section */}
          {isCompleted && (
            <Box sx={{ mt: 3 }}>
              <Typography variant="subtitle1" sx={{ fontWeight: 'bold', mb: 2 }}>
                Session Feedback
              </Typography>
              
              {/* Mentor Feedback */}
              {isMentor && (
                <Box sx={{ mb: 3, p: 2, bgcolor: 'grey.50', borderRadius: 1 }}>
                  <Typography variant="subtitle2" sx={{ mb: 2, fontWeight: 'bold' }}>
                    Your Feedback (as Mentor)
                  </Typography>
                  
                  <Box sx={{ mb: 2 }}>
                    <Typography variant="body2" sx={{ mb: 1 }}>Rating:</Typography>
                    <Rating
                      value={feedback.mentorRating}
                      onChange={(e, newValue) => setFeedback({ ...feedback, mentorRating: newValue })}
                    />
                  </Box>
                  
                  <TextField
                    fullWidth
                    label="Feedback"
                    multiline
                    rows={3}
                    value={feedback.mentorFeedback}
                    onChange={(e) => setFeedback({ ...feedback, mentorFeedback: e.target.value })}
                    sx={{ mb: 2 }}
                  />
                  
                  <TextField
                    fullWidth
                    label="Topics Discussed (comma-separated)"
                    value={feedback.mentorTopics}
                    onChange={(e) => setFeedback({ ...feedback, mentorTopics: e.target.value })}
                    placeholder="e.g., career advice, technical skills, networking"
                  />
                </Box>
              )}
              
              {/* Mentee Feedback */}
              {isMentee && (
                <Box sx={{ mb: 3, p: 2, bgcolor: 'grey.50', borderRadius: 1 }}>
                  <Typography variant="subtitle2" sx={{ mb: 2, fontWeight: 'bold' }}>
                    Your Feedback (as Mentee)
                  </Typography>
                  
                  <Box sx={{ mb: 2 }}>
                    <Typography variant="body2" sx={{ mb: 1 }}>Rating:</Typography>
                    <Rating
                      value={feedback.menteeRating}
                      onChange={(e, newValue) => setFeedback({ ...feedback, menteeRating: newValue })}
                    />
                  </Box>
                  
                  <TextField
                    fullWidth
                    label="Feedback"
                    multiline
                    rows={3}
                    value={feedback.menteeFeedback}
                    onChange={(e) => setFeedback({ ...feedback, menteeFeedback: e.target.value })}
                    sx={{ mb: 2 }}
                  />
                  
                  <TextField
                    fullWidth
                    label="Topics Discussed (comma-separated)"
                    value={feedback.menteeTopics}
                    onChange={(e) => setFeedback({ ...feedback, menteeTopics: e.target.value })}
                    placeholder="e.g., career advice, technical skills, networking"
                  />
                </Box>
              )}
              
              {/* Show other party's feedback if available */}
              {isMentor && completedSession?.mentee_feedback && (
                <Box sx={{ mb: 3, p: 2, bgcolor: 'blue.50', borderRadius: 1 }}>
                  <Typography variant="subtitle2" sx={{ mb: 2, fontWeight: 'bold' }}>
                    Mentee's Feedback
                  </Typography>
                  <Box sx={{ mb: 1 }}>
                    <Rating value={completedSession.mentee_rating || 0} readOnly />
                  </Box>
                  <Typography variant="body2">{completedSession.mentee_feedback}</Typography>
                  {completedSession.mentee_feedback_topics && completedSession.mentee_feedback_topics.length > 0 && (
                    <Box sx={{ mt: 1 }}>
                      <Typography variant="caption" color="textSecondary">
                        Topics: {completedSession.mentee_feedback_topics.join(', ')}
                      </Typography>
                    </Box>
                  )}
                </Box>
              )}
              
              {isMentee && completedSession?.mentor_feedback && (
                <Box sx={{ mb: 3, p: 2, bgcolor: 'blue.50', borderRadius: 1 }}>
                  <Typography variant="subtitle2" sx={{ mb: 2, fontWeight: 'bold' }}>
                    Mentor's Feedback
                  </Typography>
                  <Box sx={{ mb: 1 }}>
                    <Rating value={completedSession.mentor_rating || 0} readOnly />
                  </Box>
                  <Typography variant="body2">{completedSession.mentor_feedback}</Typography>
                  {completedSession.mentor_feedback_topics && completedSession.mentor_feedback_topics.length > 0 && (
                    <Box sx={{ mt: 1 }}>
                      <Typography variant="caption" color="textSecondary">
                        Topics: {completedSession.mentor_feedback_topics.join(', ')}
                      </Typography>
                    </Box>
                  )}
                </Box>
              )}
              
              <Button
                variant="contained"
                onClick={handleSaveFeedback}
                disabled={savingFeedback}
                startIcon={savingFeedback ? <CircularProgress size={20} /> : <CheckIcon />}
                fullWidth
              >
                {savingFeedback ? 'Saving...' : 'Save Feedback'}
              </Button>
            </Box>
          )}

          {error && (
            <Alert severity="error" sx={{ mt: 2 }}>
              {error}
            </Alert>
          )}
        </Box>
      </DialogContent>
      <DialogActions>
        <Button onClick={onClose} disabled={loading || savingFeedback || isCompleting}>
          Close
        </Button>
      </DialogActions>
    </Dialog>
  );
};

export default SessionDetails;
