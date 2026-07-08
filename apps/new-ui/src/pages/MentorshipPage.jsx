import { useState, useEffect, useCallback } from 'react';
import { supabase } from '@/lib/supabase';
import { useAuth } from '@/contexts/AuthContext';
import { MessageCircle, X, Send } from 'lucide-react';
import { CardSkeleton } from '@/components/Skeletons';
import EmptyState from '@/components/EmptyState';
import { useToast } from '@/components/Toast';

export default function MentorshipPage() {
  const { user } = useAuth();
  const toast = useToast();
  const [mentors, setMentors] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [search, setSearch] = useState('');
  const [selectedMentor, setSelectedMentor] = useState(null);
  const [requestForm, setRequestForm] = useState({ message: '', goals: '' });
  const [submitting, setSubmitting] = useState(false);
  const [success, setSuccess] = useState(null);

  const fetchMentors = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      let query = supabase
        .from('profiles')
        .select('id, first_name, last_name, full_name, avatar_url, current_position, current_company, mentor_topics, mentor_status, bio')
        .eq('is_mentor', true)
        .eq('mentor_status', 'approved')
        .order('full_name', { ascending: true });

      if (search) {
        query = query.or(`full_name.ilike.%${search}%,current_position.ilike.%${search}%`);
      }

      const { data, err } = await query.limit(30);
      if (err) throw err;
      setMentors(data || []);
    } catch (e) {
      setError(e.message || 'Failed to load mentors');
    } finally {
      setLoading(false);
    }
  }, [search]);

  useEffect(() => {
    const timer = setTimeout(fetchMentors, 300);
    return () => clearTimeout(timer);
  }, [fetchMentors]);

  const handleOpenRequest = (mentor) => {
    setSelectedMentor(mentor);
    setRequestForm({ message: '', goals: '' });
    setSuccess(null);
  };

  const handleCloseRequest = () => {
    setSelectedMentor(null);
    setRequestForm({ message: '', goals: '' });
  };

  const handleSubmitRequest = async () => {
    if (!user || !selectedMentor) return;
    if (!requestForm.message.trim() || requestForm.message.trim().length < 10) {
      toast.warning('Message must be at least 10 characters.');
      return;
    }
    if (requestForm.message.length > 2000) {
      toast.warning('Message must be under 2000 characters.');
      return;
    }
    if (requestForm.goals.length > 1000) {
      toast.warning('Goals must be under 1000 characters.');
      return;
    }
    setSubmitting(true);
    setError(null);
    try {
      const { data: mentor, err: mentorErr } = await supabase
        .from('profiles')
        .select('is_mentor, mentor_status')
        .eq('id', selectedMentor.id)
        .maybeSingle();
      if (mentorErr) throw mentorErr;
      if (!mentor?.is_mentor || mentor?.mentor_status !== 'approved') {
        toast.warning('This mentor is no longer available for requests.');
        return;
      }
      const { data: existing, err: checkErr } = await supabase
        .from('mentorship_requests')
        .select('id, status')
        .eq('mentee_id', user.id)
        .eq('mentor_id', selectedMentor.id)
        .in('status', ['pending', 'accepted'])
        .maybeSingle();
      if (checkErr) throw checkErr;
      if (existing) {
        toast.warning(`You already have a ${existing.status} request with this mentor.`);
        return;
      }
      const prevSuccess = success;
      setSuccess(selectedMentor.id);
      handleCloseRequest();
      const { err } = await supabase
        .from('mentorship_requests')
        .insert({
          mentee_id: user.id,
          mentor_id: selectedMentor.id,
          status: 'pending',
          message: requestForm.message.trim(),
          goals: requestForm.goals.trim(),
        });
      if (err) {
        setSuccess(prevSuccess);
        throw err;
      }
      toast.success('Mentorship request sent!');
    } catch (e) {
      setError(e.message || 'Failed to submit request');
      toast.error('Failed to submit request');
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div>
      <div className="mb-6">
        <h1 className="text-2xl font-bold text-gray-900">Find a Mentor</h1>
        <p className="mt-1 text-sm text-gray-600">Connect with experienced alumni for 1:1 guidance</p>
      </div>

      <div className="mb-6">
        <input
          type="text"
          maxLength={100}
          placeholder="Search by name or expertise..."
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          className="w-full max-w-md rounded-lg border border-gray-300 px-4 py-2 text-sm focus:border-brand-500 focus:outline-none focus:ring-1 focus:ring-brand-500"
        />
      </div>

      {error && <div className="mb-4 rounded-lg bg-red-50 p-3 text-sm text-red-700">{error}</div>}

      {loading ? (
        <div className="grid grid-cols-1 gap-6 sm:grid-cols-2 lg:grid-cols-3">
          {Array.from({ length: 6 }).map((_, i) => <CardSkeleton key={i} />)}
        </div>
      ) : mentors.length === 0 ? (
        <EmptyState
          type="mentorship"
          title="No mentors found"
          message="Try adjusting your search to find available mentors."
        />
      ) : (
        <div className="grid grid-cols-1 gap-6 sm:grid-cols-2 lg:grid-cols-3">
          {mentors.map((mentor) => (
            <div
              key={mentor.id}
              className="rounded-xl border border-gray-200 bg-white p-6 shadow-sm transition hover:shadow-md"
            >
              <div className="flex items-start gap-4">
                {mentor.avatar_url ? (
                  <img src={mentor.avatar_url} alt="" className="h-14 w-14 rounded-full object-cover" />
                ) : (
                  <div className="flex h-14 w-14 items-center justify-center rounded-full bg-brand-100 text-lg font-semibold text-brand-700">
                    {(mentor.first_name?.[0] || '?').toUpperCase()}
                  </div>
                )}
                <div className="min-w-0 flex-1">
                  <h3 className="truncate font-semibold text-gray-900">
                    {mentor.full_name || `${mentor.first_name} ${mentor.last_name}`}
                  </h3>
                  {mentor.current_position && (
                    <p className="truncate text-sm text-gray-600">{mentor.current_position}</p>
                  )}
                  {mentor.current_company && (
                    <p className="truncate text-sm text-gray-500">{mentor.current_company}</p>
                  )}
                </div>
              </div>

              {mentor.bio && (
                <p className="mt-4 line-clamp-3 text-sm text-gray-600">{mentor.bio}</p>
              )}

              {mentor.mentor_topics && mentor.mentor_topics.length > 0 && (
                <div className="mt-4 flex flex-wrap gap-2">
                  {mentor.mentor_topics.slice(0, 4).map((topic, i) => (
                    <span
                      key={i}
                      className="rounded-full bg-brand-50 px-2.5 py-0.5 text-xs font-medium text-brand-700"
                    >
                      {topic}
                    </span>
                  ))}
                </div>
              )}

              <div className="mt-4 flex gap-2">
                {success === mentor.id ? (
                  <div className="flex w-full items-center justify-center gap-2 rounded-lg bg-green-50 px-4 py-2 text-sm font-semibold text-green-700">
                    Request sent!
                  </div>
                ) : (
                  <button
                    onClick={() => handleOpenRequest(mentor)}
                    className="flex flex-1 items-center justify-center gap-2 rounded-lg bg-brand-600 px-4 py-2 text-sm font-semibold text-white transition hover:bg-brand-700"
                  >
                    <MessageCircle className="h-4 w-4" />
                    Request Session
                  </button>
                )}
              </div>
            </div>
          ))}
        </div>
      )}

      {/* Request Modal */}
      {selectedMentor && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-2xl bg-white p-6 shadow-xl">
            <div className="mb-4 flex items-center justify-between">
              <h3 className="text-lg font-semibold text-gray-900">
                Request Session with {selectedMentor.full_name || `${selectedMentor.first_name} ${selectedMentor.last_name}`}
              </h3>
              <button onClick={handleCloseRequest} className="rounded-lg p-1 text-gray-400 hover:bg-gray-100">
                <X className="h-5 w-5" />
              </button>
            </div>
            <div className="space-y-4">
              <div>
                <label className="mb-1 block text-sm font-medium text-gray-700">Message</label>
                <textarea
                  value={requestForm.message}
                  onChange={(e) => setRequestForm({ ...requestForm, message: e.target.value })}
                  rows={4}
                  placeholder="Introduce yourself and why you'd like to connect..."
                  className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-brand-500 focus:outline-none focus:ring-1 focus:ring-brand-500"
                />
              </div>
              <div>
                <label className="mb-1 block text-sm font-medium text-gray-700">Goals</label>
                <textarea
                  value={requestForm.goals}
                  onChange={(e) => setRequestForm({ ...requestForm, goals: e.target.value })}
                  rows={3}
                  placeholder="What do you hope to achieve?"
                  className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-brand-500 focus:outline-none focus:ring-1 focus:ring-brand-500"
                />
              </div>
            </div>
            <div className="mt-6 flex gap-3">
              <button
                onClick={handleCloseRequest}
                className="flex-1 rounded-lg border border-gray-300 px-4 py-2 text-sm font-medium text-gray-600 transition hover:bg-gray-50"
              >
                Cancel
              </button>
              <button
                onClick={handleSubmitRequest}
                disabled={submitting || !requestForm.message.trim()}
                className="flex flex-1 items-center justify-center gap-2 rounded-lg bg-brand-600 px-4 py-2 text-sm font-semibold text-white transition hover:bg-brand-700 disabled:opacity-60"
              >
                <Send className="h-4 w-4" />
                {submitting ? 'Sending...' : 'Send Request'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
