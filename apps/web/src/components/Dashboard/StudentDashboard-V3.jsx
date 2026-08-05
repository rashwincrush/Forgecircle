import React, { useEffect, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import {
  getDashboardSummaryForUser,
  recommendJobsForUser,
  recommendMentorsForUser,
  recommendEventsForUser,
} from '../../api/dashboard';
import logger from '../../utils/logger';
import {
  UsersIcon,
  BriefcaseIcon,
  AcademicCapIcon,
  ArrowUpIcon,
  MinusIcon,
  ClockIcon,
  ExclamationCircleIcon,
} from '@heroicons/react/24/outline';
import ProfileCompletenessCard from './ProfileCompletenessCard';
import MatchScoreRing from './MatchScoreRing';
import MatchBadge from './MatchBadge';
import DrivesMatchingProfile from './DrivesMatchingProfile';
import JobDeadlineAlerts from './JobDeadlineAlerts';
import PlacementOutcomePrediction from './PlacementOutcomePrediction';
import './alumni-dashboard-v3.css';
import '../Layout/v3-unified-components.css';

export default function StudentDashboardV3() {
  const { user, profile } = useAuth();
  const navigate = useNavigate();
  const userName = profile?.full_name || user?.email || 'Student';

  const [summary, setSummary] = useState(null);
  const [recommendedJobs, setRecommendedJobs] = useState([]);
  const [recommendedMentors, setRecommendedMentors] = useState([]);
  const [recommendedEvents, setRecommendedEvents] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    let isMounted = true;
    async function fetchSummary() {
      if (!user?.id) return;
      setLoading(true);
      setError(null);
      try {
        const rpcPromise = getDashboardSummaryForUser(user.id);
        const timeoutPromise = new Promise((_, reject) => setTimeout(() => reject(new Error('timeout')), 8000));
        const data = await Promise.race([rpcPromise, timeoutPromise]);
        if (!isMounted) return;
        setSummary(data || {});
      } catch (err) {
        if (!isMounted) return;
        logger.error('StudentDashboardV3 summary error:', err);
        setError(err);
        // No toast — inline alert is the single error surface
      } finally {
        if (isMounted) setLoading(false);
      }
    }
    fetchSummary();
    return () => { isMounted = false; };
  }, [user?.id]);

  // P1: Fetch personalized recommendations via deterministic scoring RPCs
  // These use department/industry/skills/location matching — zero AI cost.
  // Falls back to summary's lists if RPCs return empty or error.
  useEffect(() => {
    let isMounted = true;
    async function fetchRecommendations() {
      if (!user?.id) return;
      try {
        const [jobsRes, mentorsRes, eventsRes] = await Promise.allSettled([
          recommendJobsForUser(3, 0),
          recommendMentorsForUser(3, 0),
          recommendEventsForUser(3, 0),
        ]);
        if (!isMounted) return;
        if (jobsRes.status === 'fulfilled' && !jobsRes.value?.error) {
          const items = jobsRes.value?.items || [];
          if (items.length > 0) setRecommendedJobs(items);
        }
        if (mentorsRes.status === 'fulfilled' && !mentorsRes.value?.error) {
          const items = mentorsRes.value?.items || [];
          if (items.length > 0) setRecommendedMentors(items);
        }
        if (eventsRes.status === 'fulfilled' && !eventsRes.value?.error) {
          const items = eventsRes.value?.items || [];
          if (items.length > 0) setRecommendedEvents(items);
        }
      } catch (err) {
        // Non-fatal: fall back to summary's lists
        logger.warn('StudentDashboardV3 recommendations fetch failed, will use fallback:', err);
      }
    }
    fetchRecommendations();
    return () => { isMounted = false; };
  }, [user?.id]);

  const counts = summary || {};
  // Prefer scored recommendations; fall back to summary's lists
  const jobs = recommendedJobs.length > 0 ? recommendedJobs : (summary?.recommended_jobs_list || []);
  const events = recommendedEvents.length > 0 ? recommendedEvents : (summary?.upcoming_events_list || []);
  const mentors = recommendedMentors;

  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1 className="v3-page-title">{`Welcome back, ${userName.split(' ')[0] || 'Student'}`}</h1>
        <p className="v3-page-subtitle">Your campus career dashboard.</p>
      </header>
      {error && !loading && (
        <div className="v3-card v3-card-error">
          <ExclamationCircleIcon className="v3-error-icon" />
          <span>Some dashboard data could not load.</span>
          <button
            onClick={() => window.location.reload()}
            className="ml-3 px-3 py-1 text-sm rounded-lg bg-ocean-600 text-white hover:bg-ocean-700 transition-colors"
          >
            Retry
          </button>
        </div>
      )}

      {/* Feature J1: Profile Strength — top of dashboard for immediate visibility */}
      <div style={{ marginBottom: '20px', maxWidth: '420px' }}>
        <ProfileCompletenessCard onNavigateToProfile={() => navigate('/profile')} />
      </div>

      <section className="v3-stats-grid">
        <div className="v3-stat-card">
          <div className="v3-stat-icon"><UsersIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Alumni Network</div>
            <div className="v3-stat-value">{loading ? '—' : error ? 'Unavailable' : (counts.total_alumni ?? 0).toLocaleString()}</div>
            <div className="v3-stat-change positive"><ArrowUpIcon /> Connect</div>
          </div>
        </div>
        <div className="v3-stat-card">
          <div className="v3-stat-icon"><AcademicCapIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Mentors</div>
            <div className="v3-stat-value">{loading ? '—' : error ? 'Unavailable' : (counts.active_mentors ?? 0)}</div>
            <div className="v3-stat-change positive"><ArrowUpIcon /> Find a mentor</div>
          </div>
        </div>
        <div className="v3-stat-card">
          <div className="v3-stat-icon"><BriefcaseIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Open Jobs</div>
            <div className="v3-stat-value">{loading ? '—' : error ? 'Unavailable' : (counts.active_jobs ?? 0)}</div>
            <div className="v3-stat-change"><MinusIcon /> Active postings</div>
          </div>
        </div>
      </section>

      <div className="v3-dashboard-content">
        <section className="v3-card">
          <div className="v3-card-header">
            <h2 className="v3-card-title">Recommended Jobs</h2>
            <Link to="/jobs" className="v3-btn v3-btn-outline v3-btn-sm">View all →</Link>
          </div>
          {loading ? (
            <div className="v3-skeleton-list"><div className="v3-skeleton-row" /><div className="v3-skeleton-row" /></div>
          ) : jobs.length === 0 ? (
            <div className="v3-empty-state">
              <BriefcaseIcon className="v3-empty-icon" />
              <div className="v3-empty-title">Add your skills to unlock job recommendations</div>
              <div className="v3-empty-subtitle" style={{ fontSize: '13px', color: '#6b7280', marginTop: '4px' }}>
                Based on your department, you'd see personalized job matches here.
              </div>
              <Link to="/profile" className="v3-btn v3-btn-primary v3-btn-sm" style={{ marginTop: '12px' }}>
                Complete Profile
              </Link>
            </div>
          ) : (
            <div className="v3-card-content">
              <div className="v3-job-list">
                {jobs.slice(0, 3).map((job, idx) => {
                  const isNew = job.created_at && (Date.now() - new Date(job.created_at).getTime()) < 24 * 60 * 60 * 1000;
                  const allReasons = [
                    ...(job.match_reasons || []),
                    ...(job.alumni_colleague_count > 0 ? [{ field: 'alumni', label: `${job.alumni_colleague_count} alumni here` }] : []),
                  ];
                  return (
                    <Link key={job.id || idx} to={job.id ? `/jobs/${job.id}` : '/jobs'} className="v3-job-row v3-clickable-row">
                      <div className="v3-job-info" style={{ flex: 1, minWidth: 0 }}>
                        <div style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
                          <span className="v3-job-title">{job.title || 'Open Position'}</span>
                          {isNew && (
                            <span style={{
                              fontSize: '10px', fontWeight: 700, color: '#475569',
                              background: '#f1f5f9', padding: '1px 6px', borderRadius: '8px',
                            }}>
                              NEW
                            </span>
                          )}
                        </div>
                        <div className="v3-job-meta">{job.company_name || job.company || 'ForgeCircle Partner'} · {job.location || 'Remote'}</div>
                        {allReasons.length > 0 && (
                          <div style={{ marginTop: '4px' }}>
                            <MatchBadge reason={allReasons} maxBadges={3} />
                          </div>
                        )}
                      </div>
                      {job.match_score != null && job.match_score > 0 && (
                        <MatchScoreRing score={job.match_score * 10} size={44} />
                      )}
                    </Link>
                  );
                })}
              </div>
            </div>
          )}
        </section>

        {mentors.length > 0 && (
          <section className="v3-card">
            <div className="v3-card-header">
              <h2 className="v3-card-title">Mentors who can guide you</h2>
              <Link to="/mentorship" className="v3-btn v3-btn-outline v3-btn-sm">View all →</Link>
            </div>
            <div className="v3-card-content">
              <div className="v3-job-list">
                {mentors.slice(0, 3).map((mentor, idx) => (
                  <Link key={mentor.user_id || idx} to={mentor.user_id ? `/profile/${mentor.user_id}` : '/mentorship'} className="v3-job-row v3-clickable-row">
                    <div className="v3-job-info" style={{ flex: 1, minWidth: 0 }}>
                      <div className="v3-job-title">{mentor.full_name || 'Mentor'}</div>
                      <div className="v3-job-meta">{mentor.current_position || mentor.headline || ''} {mentor.current_company ? `· ${mentor.current_company}` : ''}</div>
                      {mentor.match_reasons && mentor.match_reasons.length > 0 && (
                        <div style={{ marginTop: '4px' }}>
                          <MatchBadge reason={mentor.match_reasons} maxBadges={3} />
                        </div>
                      )}
                    </div>
                    {mentor.match_score != null && mentor.match_score > 0 && (
                      <MatchScoreRing score={mentor.match_score * 10} size={44} />
                    )}
                    {mentor.is_accepting_mentees && !mentor.match_score && (
                      <span className="fc-status-pill fc-status-success">Available</span>
                    )}
                  </Link>
                ))}
              </div>
            </div>
          </section>
        )}

        <section className="fc-content-card">
          <div className="fc-card-header">
            <h2>Events you might like</h2>
            <Link to="/events" className="fc-card-link">View all →</Link>
          </div>
          {loading ? (
            <div className="fc-skeleton-list"><div className="fc-skeleton-row" /><div className="fc-skeleton-row" /></div>
          ) : events.length === 0 ? (
            <div className="fc-empty-state">
              <ClockIcon className="fc-empty-icon" />
              <div className="fc-empty-title">No events match your interests yet</div>
              <div className="fc-empty-text">Add tags like 'AI', 'Career Fair' to get event recommendations.</div>
              <Link to="/profile" className="v3-btn v3-btn-primary v3-btn-sm" style={{ marginTop: '12px' }}>
                Add Interests
              </Link>
            </div>
          ) : (
            <div className="fc-event-list">
              {events.slice(0, 3).map((event, idx) => {
                const allReasons = event.match_reasons || [];
                return (
                  <Link key={event.id || idx} to={event.id ? `/events/${event.id}` : '/events'} className="fc-event-row fc-clickable-row">
                    <div className="fc-event-date">
                      <div className="fc-event-month">{event.start_date ? new Date(event.start_date).toLocaleString('en-US', { month: 'short' }) : 'TBD'}</div>
                      <div className="fc-event-day">{event.start_date ? new Date(event.start_date).getDate() : '—'}</div>
                    </div>
                    <div className="fc-event-info" style={{ flex: 1, minWidth: 0 }}>
                      <div className="fc-event-title">{event.title || 'Campus Event'}</div>
                      <div className="fc-event-meta">{event.start_date ? new Date(event.start_date).toLocaleDateString('en-US', { weekday: 'short', month: 'long', day: 'numeric' }) : 'Date TBD'}</div>
                      {allReasons.length > 0 && (
                        <div style={{ marginTop: '4px' }}>
                          <MatchBadge reason={allReasons} maxBadges={2} />
                        </div>
                      )}
                    </div>
                  </Link>
                );
              })}
            </div>
          )}
        </section>
      </div>

      {/* Feature I4: Job deadline alerts + G2: Drives matching profile + G4: Placement prediction */}
      <div style={{ marginTop: '20px', display: 'flex', flexDirection: 'column', gap: '20px', maxWidth: '500px' }}>
        <JobDeadlineAlerts />
        <DrivesMatchingProfile />
        <PlacementOutcomePrediction />
      </div>
    </div>
  );
}
