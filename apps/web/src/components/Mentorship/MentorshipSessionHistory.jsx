import React, { useState, useEffect } from 'react';
import PropTypes from 'prop-types';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import {
  CalendarDaysIcon,
  ClockIcon,
  StarIcon,
  CheckCircleIcon,
  XCircleIcon,
  ArrowRightIcon
} from '@heroicons/react/24/outline';

/**
 * MentorshipSessionHistory — Displays session history for a mentorship relationship
 * Includes: scheduled sessions, notes, goals, feedback ratings, duration
 *
 * Props:
 * - relationshipId: UUID of the mentorship relationship
 */
const MentorshipSessionHistory = ({ relationshipId }) => {
  const [sessions, setSessions] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    if (!relationshipId) return;
    let mounted = true;
    const fetchSessions = async () => {
      try {
        setLoading(true);
        let data = null;
        let rpcError = null;
        try {
          const result = await supabase.rpc('get_mentorship_session_history', {
            p_relationship_id: relationshipId
          });
          data = result.data;
          rpcError = result.error;
        } catch (e) {
          rpcError = e;
        }

        if (rpcError || !data) {
          // Fallback: query existing mentorship_sessions table directly
          const fallback = await supabase
            .from('mentorship_sessions')
            .select('id, mentorship_request_id, scheduled_time, duration_minutes, status, notes, created_at')
            .eq('mentorship_request_id', relationshipId)
            .order('scheduled_time', { ascending: false });
          if (fallback.error) throw fallback.error;
          data = (fallback.data || []).map((s) => ({
            session_id: s.id,
            scheduled_at: s.scheduled_time,
            started_at: s.start_time,
            ended_at: s.end_time,
            status: s.status,
            mentor_notes: s.mentor_notes,
            goals: s.goals,
            duration_minutes: s.start_time && s.end_time
              ? Math.round((new Date(s.end_time) - new Date(s.start_time)) / 60000)
              : null,
            rating: null,
            feedback_text: null,
          }));
        }

        if (!mounted) return;
        setSessions(data || []);
      } catch (err) {
        logger.error('Session history fetch error:', err);
        if (mounted) setError('Could not load session history');
      } finally {
        if (mounted) setLoading(false);
      }
    };
    fetchSessions();
    return () => { mounted = false; };
  }, [relationshipId]);

  const getStatusIcon = (status) => {
    switch (status) {
      case 'completed': return <CheckCircleIcon className="w-5 h-5 text-green-500" />;
      case 'cancelled': return <XCircleIcon className="w-5 h-5 text-red-500" />;
      case 'scheduled': return <CalendarDaysIcon className="w-5 h-5 text-blue-500" />;
      case 'in_progress': return <ClockIcon className="w-5 h-5 text-yellow-500" />;
      default: return <ClockIcon className="w-5 h-5 text-gray-400" />;
    }
  };

  if (loading) {
    return (
      <div className="py-8 text-center">
        <div className="animate-spin rounded-full h-8 w-8 border-t-2 border-b-2 border-indigo-500 mx-auto"></div>
        <p className="mt-2 text-sm text-gray-500">Loading sessions...</p>
      </div>
    );
  }

  if (error) {
    return (
      <div className="p-4 bg-red-50 border border-red-200 rounded-lg">
        <p className="text-sm text-red-700">{error}</p>
      </div>
    );
  }

  if (!sessions.length) {
    return (
      <div className="p-6 bg-gray-50 border border-gray-200 rounded-lg text-center">
        <CalendarDaysIcon className="w-10 h-10 text-gray-400 mx-auto mb-2" />
        <p className="text-sm text-gray-600">No sessions scheduled yet.</p>
        <p className="text-xs text-gray-500 mt-1">Schedule your first session from the mentorship dashboard.</p>
      </div>
    );
  }

  return (
    <div className="space-y-4">
      <h3 className="text-lg font-semibold text-gray-900">Session History</h3>
      <div className="space-y-3">
        {sessions.map((session) => (
          <div
            key={session.session_id}
            className="bg-white border border-gray-200 rounded-lg p-4 hover:shadow-sm transition-shadow"
          >
            <div className="flex items-start justify-between">
              <div className="flex items-start space-x-3">
                <div className="flex-shrink-0 mt-0.5">
                  {getStatusIcon(session.status)}
                </div>
                <div>
                  <p className="text-sm font-medium text-gray-900">
                    {session.scheduled_at
                      ? new Date(session.scheduled_at).toLocaleString()
                      : 'Unscheduled'}
                  </p>
                  <div className="flex items-center gap-2 mt-1">
                    {session.duration_minutes && (
                      <span className="inline-flex items-center text-xs text-gray-500">
                        <ClockIcon className="w-3 h-3 mr-1" />
                        {session.duration_minutes} min
                      </span>
                    )}
                    {session.rating && (
                      <span className="inline-flex items-center text-xs text-amber-600">
                        <StarIcon className="w-3 h-3 mr-1" />
                        {session.rating}/5
                      </span>
                    )}
                    <span className="inline-flex items-center px-2 py-0.5 rounded text-xs font-medium bg-gray-100 text-gray-700 capitalize">
                      {session.status}
                    </span>
                  </div>
                </div>
              </div>
            </div>

            {session.goals && session.goals.length > 0 && (
              <div className="mt-3 pl-8">
                <p className="text-xs font-medium text-gray-500 uppercase tracking-wider">Goals</p>
                <ul className="mt-1 space-y-1">
                  {session.goals.map((goal, idx) => (
                    <li key={idx} className="flex items-start text-sm text-gray-700">
                      <ArrowRightIcon className="w-3 h-3 text-indigo-500 mt-1 mr-1 flex-shrink-0" />
                      {typeof goal === 'string' ? goal : goal?.text || JSON.stringify(goal)}
                    </li>
                  ))}
                </ul>
              </div>
            )}

            {session.mentor_notes && (
              <div className="mt-3 pl-8">
                <p className="text-xs font-medium text-gray-500 uppercase tracking-wider">Notes</p>
                <p className="mt-1 text-sm text-gray-700">{session.mentor_notes}</p>
              </div>
            )}

            {session.feedback_text && (
              <div className="mt-3 pl-8 bg-gray-50 rounded p-2">
                <p className="text-xs font-medium text-gray-500 uppercase tracking-wider">Feedback</p>
                <p className="mt-1 text-sm text-gray-700 italic">"{session.feedback_text}"</p>
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
};

MentorshipSessionHistory.propTypes = {
  relationshipId: PropTypes.string.isRequired,
};

export default MentorshipSessionHistory;
