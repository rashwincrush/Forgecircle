import { useState, useEffect, useCallback } from 'react';
import { supabase } from '@/lib/supabase';
import { MessageCircle } from 'lucide-react';

export default function MentorshipPage() {
  const [mentors, setMentors] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [search, setSearch] = useState('');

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

  return (
    <div>
      <div className="mb-6">
        <h1 className="text-2xl font-bold text-gray-900">Find a Mentor</h1>
        <p className="mt-1 text-sm text-gray-600">Connect with experienced alumni for 1:1 guidance</p>
      </div>

      {/* Search */}
      <div className="mb-6">
        <input
          type="text"
          placeholder="Search by name or expertise..."
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          className="w-full max-w-md rounded-lg border border-gray-300 px-4 py-2 text-sm focus:border-brand-500 focus:outline-none focus:ring-1 focus:ring-brand-500"
        />
      </div>

      {/* Results */}
      {loading ? (
        <div className="flex justify-center py-12">
          <div className="h-8 w-8 animate-spin rounded-full border-4 border-brand-200 border-t-brand-600" />
        </div>
      ) : error ? (
        <div className="rounded-lg bg-red-50 p-4 text-sm text-red-700">{error}</div>
      ) : mentors.length === 0 ? (
        <div className="rounded-xl border border-dashed border-gray-300 p-12 text-center text-gray-500">
          No mentors found. Try adjusting your search.
        </div>
      ) : (
        <div className="grid grid-cols-1 gap-6 sm:grid-cols-2 lg:grid-cols-3">
          {mentors.map((mentor) => (
            <div
              key={mentor.id}
              className="rounded-xl border border-gray-200 bg-white p-6 shadow-sm transition hover:shadow-md"
            >
              <div className="flex items-start gap-4">
                {mentor.avatar_url ? (
                  <img
                    src={mentor.avatar_url}
                    alt=""
                    className="h-14 w-14 rounded-full object-cover"
                  />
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
                <button className="flex flex-1 items-center justify-center gap-2 rounded-lg bg-brand-600 px-4 py-2 text-sm font-semibold text-white transition hover:bg-brand-700">
                  <MessageCircle className="h-4 w-4" />
                  Request Session
                </button>
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
