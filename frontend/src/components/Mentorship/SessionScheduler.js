// DEPRECATED: This component is not mounted anywhere. Use ScheduleVideoSessionModal or ScheduleSession instead.
// TODO: Remove after confirming no downstream references.
import React, { useState, useEffect, useRef } from 'react';
import { supabase } from '../../utils/supabase';
import { toast } from 'react-hot-toast';
import { useAuth } from '../../contexts/AuthContext';
import {
  CalendarIcon,
  ClockIcon,
  VideoCameraIcon,
  DocumentTextIcon,
  XMarkIcon
} from '@heroicons/react/24/outline';
import logger from '../../utils/logger';

const SessionScheduler = ({ mentorshipRequestId, onSuccess }) => {
  const [formData, setFormData] = useState({
    scheduled_time: '',
    scheduled_date: '',
    duration_minutes: 30,
    meeting_url: '',
    notes: ''
  });
  const [error, setError] = useState(null);

  const [loading, setLoading] = useState(false);
  const [mentorshipRequest, setMentorshipRequest] = useState(null);
  const [showForm, setShowForm] = useState(false);
  const { user } = useAuth();
  const [isMentor, setIsMentor] = useState(false);
  const sessionListener = useRef(null);

  useEffect(() => {
    if (mentorshipRequestId) {
      fetchMentorshipRequest();
    }

    const listenerRef = sessionListener.current;
    return () => {
      if (listenerRef) {
        listenerRef.unsubscribe();
      }
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [mentorshipRequestId]);

  const fetchMentorshipRequest = async () => {
    try {
      const { data: req, error } = await supabase
        .from('mentorship_requests')
        .select(`*`)
        .eq('id', mentorshipRequestId)
        .single();

      if (error) throw error;

      // Hydrate identities
      const ids = [req.mentor_id, req.mentee_id].filter(Boolean);
      let idMap = new Map();
      if (ids.length) {
        const { data: pubs } = await supabase
          .from('alumni_directory_public')
          .select('id, full_name, avatar_url')
          .in('id', ids);
        (pubs || []).forEach(p => idMap.set(p.id, p));
      }

      const hydrated = {
        ...req,
        mentor: idMap.get(req.mentor_id) || { id: req.mentor_id, full_name: 'Mentor', avatar_url: null },
        mentee: idMap.get(req.mentee_id) || { id: req.mentee_id, full_name: 'Mentee', avatar_url: null }
      };

      setMentorshipRequest(hydrated);
      // Check if the current user is the mentor for this request
      if (hydrated && user && hydrated.mentor_id === user.id) {
        setIsMentor(true);
      }
    } catch (error) {
      logger.error('Error fetching mentorship request:', error);
      setError('Failed to load mentorship request details');
      toast.error('Failed to load mentorship request details');
    }
  };

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData(prev => ({
      ...prev,
      [name]: value
    }));
  };

  const handleDateTimeChange = () => {
    // Combine date and time into ISO string
    if (formData.scheduled_date && formData.scheduled_time) {
      const dateTimeString = `${formData.scheduled_date}T${formData.scheduled_time}:00`;
      const scheduled_time = new Date(dateTimeString).toISOString();

      setFormData(prev => ({
        ...prev,
        scheduled_time
      }));
    }
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setLoading(true);

    try {
      // Combine date and time into ISO string for final submission
      const dateTimeString = `${formData.scheduled_date}T${formData.scheduled_time}:00`;
      const scheduled_start_time = new Date(dateTimeString).toISOString();

      // Calculate end time based on duration
      const durationMinutes = parseInt(formData.duration_minutes);
      const scheduled_end_time = new Date(new Date(dateTimeString).getTime() + durationMinutes * 60000).toISOString();

      // Use RPC function to schedule session (proper authorization)
      // eslint-disable-next-line no-unused-vars
      const { data, error } = await supabase.rpc('schedule_mentorship_video_session', {
        p_mentorship_request_id: mentorshipRequestId,
        p_scheduled_start_time: scheduled_start_time,
        p_scheduled_end_time: scheduled_end_time,
        p_timezone: 'Asia/Kolkata',
        p_meeting_url: formData.meeting_url,
        p_session_notes: formData.notes,
        p_duration_minutes: durationMinutes
      });

      if (error) throw error;

      toast.success('Mentorship session scheduled successfully!');
      setShowForm(false);
      if (onSuccess) onSuccess();

      // Reset form
      setFormData({
        scheduled_time: '',
        scheduled_date: '',
        duration_minutes: 30,
        meeting_url: '',
        notes: ''
      });
    } catch (error) {
      logger.error('Error scheduling session:', error);
      toast.error(error.message || 'Failed to schedule session');
    } finally {
      setLoading(false);
    }
  };

  const formatDate = (dateString) => {
    return new Date(dateString).toLocaleDateString('en-US', {
      year: 'numeric',
      month: 'long',
      day: 'numeric'
    });
  };

  const formatTime = (dateString) => {
    return new Date(dateString).toLocaleTimeString('en-US', {
      hour: '2-digit',
      minute: '2-digit'
    });
  };

  // Only render the scheduler if the user is the mentor and the request is approved
  if (!isMentor || !mentorshipRequest || mentorshipRequest.status !== 'approved') {
    // Optionally, return a message or null if the user is not authorized
    return null;
  }

  // Show error state
  if (error) {
    return (
      <div className="bg-red-50 border border-red-200 rounded-lg p-4 mb-6">
        <p className="text-red-600">{error}</p>
      </div>
    );
  }

  // Show loading state
  if (!mentorshipRequest) {
    return (
      <div className="bg-gray-50 border border-gray-200 rounded-lg p-6 mb-6">
        <div className="animate-pulse flex space-x-4">
          <div className="flex-1 space-y-4 py-1">
            <div className="h-4 bg-gray-200 rounded w-3/4"></div>
            <div className="space-y-2">
              <div className="h-4 bg-gray-200 rounded"></div>
              <div className="h-4 bg-gray-200 rounded w-5/6"></div>
            </div>
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="bg-white rounded-lg shadow-md p-6 mb-6">
      <div className="flex justify-between items-center mb-4">
        <h3 className="text-xl font-bold text-gray-800">Mentorship Session Scheduler</h3>
        <button
          onClick={() => setShowForm(!showForm)}
          className="bg-blue-600 hover:bg-blue-700 text-white py-2 px-4 rounded-md flex items-center"
        >
          {showForm ? (
            <>
              <XMarkIcon className="w-5 h-5 mr-2" />
              Cancel
            </>
          ) : (
            <>
              <CalendarIcon className="w-5 h-5 mr-2" />
              Schedule Session
            </>
          )}
        </button>
      </div>

      {mentorshipRequest && (
        <div className="mb-4 text-gray-700">
          <p>
            <span className="font-semibold">Mentor:</span> {mentorshipRequest.mentor.full_name}
          </p>
          <p>
            <span className="font-semibold">Mentee:</span> {mentorshipRequest.mentee.full_name}
          </p>
          <p>
            <span className="font-semibold">Status:</span>{' '}
            <span className={`font-medium ${
              mentorshipRequest.status === 'approved' ? 'text-green-600' :
              mentorshipRequest.status === 'pending' ? 'text-yellow-600' : 'text-red-600'
            }`}>
              {mentorshipRequest.status.charAt(0).toUpperCase() + mentorshipRequest.status.slice(1)}
            </span>
          </p>
          {mentorshipRequest.is_video_session_scheduled && (
            <p>
              <span className="font-semibold">Scheduled:</span>{' '}
              <span className="text-blue-600">
                {formatDate(mentorshipRequest.scheduled_start_time)} at {formatTime(mentorshipRequest.scheduled_start_time)}
              </span>
            </p>
          )}
          {mentorshipRequest.meeting_url && (
            <p>
              <span className="font-semibold">Meeting Link:</span>{' '}
              <a
                href={mentorshipRequest.meeting_url}
                target="_blank"
                rel="noopener noreferrer"
                className="text-blue-600 hover:underline"
              >
                Join Meeting
              </a>
            </p>
          )}
        </div>
      )}

      {showForm && (
        <form onSubmit={handleSubmit} className="space-y-4">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Date
              </label>
              <div className="relative">
                <div className="absolute inset-y-0 left-0 flex items-center pl-3 pointer-events-none">
                  <CalendarIcon className="w-5 h-5 text-gray-500" />
                </div>
                <input
                  type="date"
                  name="scheduled_date"
                  value={formData.scheduled_date}
                  onChange={handleChange}
                  onBlur={handleDateTimeChange}
                  className="pl-10 w-full py-2 px-4 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500"
                  required
                />
              </div>
            </div>

            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Time
              </label>
              <div className="relative">
                <div className="absolute inset-y-0 left-0 flex items-center pl-3 pointer-events-none">
                  <ClockIcon className="w-5 h-5 text-gray-500" />
                </div>
                <input
                  type="time"
                  name="scheduled_time"
                  value={formData.scheduled_time}
                  onChange={handleChange}
                  onBlur={handleDateTimeChange}
                  className="pl-10 w-full py-2 px-4 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500"
                  required
                />
              </div>
            </div>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Duration (minutes)
            </label>
            <select
              name="duration_minutes"
              value={formData.duration_minutes}
              onChange={handleChange}
              className="w-full py-2 px-4 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500"
              required
            >
              <option value="15">15 minutes</option>
              <option value="30">30 minutes</option>
              <option value="45">45 minutes</option>
              <option value="60">60 minutes (1 hour)</option>
              <option value="90">90 minutes (1.5 hours)</option>
              <option value="120">120 minutes (2 hours)</option>
            </select>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Meeting URL (Zoom, Google Meet, etc.)
            </label>
            <div className="relative">
              <div className="absolute inset-y-0 left-0 flex items-center pl-3 pointer-events-none">
                <VideoCameraIcon className="w-5 h-5 text-gray-500" />
              </div>
              <input
                type="url"
                name="meeting_url"
                value={formData.meeting_url}
                onChange={handleChange}
                placeholder="https://zoom.us/j/123456789"
                className="pl-10 w-full py-2 px-4 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500"
                required
              />
            </div>
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Notes (optional)
            </label>
            <div className="relative">
              <div className="absolute inset-y-0 left-0 flex items-center pl-3 pointer-events-none">
                <DocumentTextIcon className="w-5 h-5 text-gray-500" />
              </div>
              <textarea
                name="notes"
                value={formData.notes}
                onChange={handleChange}
                placeholder="Topics to discuss, preparation required, etc."
                className="pl-10 w-full py-2 px-4 border border-gray-300 rounded-md focus:outline-none focus:ring-2 focus:ring-blue-500"
                rows="3"
              />
            </div>
          </div>

          <div className="flex justify-end">
            <button
              type="button"
              onClick={() => setShowForm(false)}
              className="mr-2 bg-gray-300 hover:bg-gray-400 text-gray-800 py-2 px-4 rounded-md"
            >
              Cancel
            </button>
            <button
              type="submit"
              disabled={loading}
              className="bg-blue-600 hover:bg-blue-700 text-white py-2 px-4 rounded-md flex items-center"
            >
              {loading ? (
                <>
                  <span className="animate-spin rounded-full h-4 w-4 border-b-2 border-white mr-2"></span>
                  Scheduling...
                </>
              ) : (
                <>Schedule Session</>
              )}
            </button>
          </div>
        </form>
      )}
    </div>
  );
};

export default SessionScheduler;
