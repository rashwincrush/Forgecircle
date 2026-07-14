import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';
import {
  UsersIcon,
  BriefcaseIcon,
  AcademicCapIcon,
  ArrowUpIcon,
  MinusIcon,
  ClockIcon,
  ExclamationCircleIcon,
} from '@heroicons/react/24/outline';
import './alumni-dashboard-v3.css';

export default function StudentDashboardV3() {
  const { user, profile } = useAuth();
  const userName = profile?.full_name || user?.email || 'Student';

  const [summary, setSummary] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    let isMounted = true;
    async function fetchSummary() {
      if (!user?.id) return;
      setLoading(true);
      setError(null);
      try {
        const rpcPromise = supabase.rpc('get_dashboard_summary_for_user', { p_user_id: user.id });
        const timeoutPromise = new Promise((_, reject) => setTimeout(() => reject(new Error('timeout')), 8000));
        const { data, error } = await Promise.race([rpcPromise, timeoutPromise]);
        if (!isMounted) return;
        if (error) throw error;
        setSummary(data || {});
      } catch (err) {
        if (!isMounted) return;
        logger.error('StudentDashboardV3 summary error:', err);
        setError(err);
        toast.error('Failed to load dashboard stats.');
      } finally {
        if (isMounted) setLoading(false);
      }
    }
    fetchSummary();
    return () => { isMounted = false; };
  }, [user?.id]);

  const counts = summary?.counts || {};
  const upcomingEvents = summary?.upcoming_events_list || [];
  const recommendedJobs = summary?.recommended_jobs_list || [];

  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{`Welcome back, ${userName.split(' ')[0] || 'Student'}`}</h1>
        <p>Your campus career dashboard.</p>
      </header>
      {error && !loading && (
        <div className="fc-error-banner">
          <ExclamationCircleIcon className="fc-error-icon" />
          <span>Some dashboard data could not load. Please refresh.</span>
        </div>
      )}

      <section className="fc-stat-grid">
        <div className="fc-stat-card">
          <div className="fc-stat-icon teal"><UsersIcon /></div>
          <div className="fc-stat-meta">
            <div className="fc-stat-label">Alumni Network</div>
            <div className="fc-stat-value">{loading ? '—' : (counts.total_alumni ?? 0).toLocaleString()}</div>
            <div className="fc-stat-change up"><ArrowUpIcon /> Connect</div>
          </div>
        </div>
        <div className="fc-stat-card">
          <div className="fc-stat-icon purple"><AcademicCapIcon /></div>
          <div className="fc-stat-meta">
            <div className="fc-stat-label">Mentors</div>
            <div className="fc-stat-value">{loading ? '—' : (counts.active_mentors ?? 0)}</div>
            <div className="fc-stat-change up"><ArrowUpIcon /> Find a mentor</div>
          </div>
        </div>
        <div className="fc-stat-card">
          <div className="fc-stat-icon amber"><BriefcaseIcon /></div>
          <div className="fc-stat-meta">
            <div className="fc-stat-label">Open Jobs</div>
            <div className="fc-stat-value">{loading ? '—' : (counts.active_jobs ?? 0)}</div>
            <div className="fc-stat-change neutral"><MinusIcon /> Active postings</div>
          </div>
        </div>
      </section>

      <div className="fc-dashboard-content">
        <section className="fc-content-card">
          <div className="fc-card-header">
            <h2>Recommended Jobs</h2>
            <Link to="/jobs" className="fc-card-link">View all →</Link>
          </div>
          {loading ? (
            <div className="fc-skeleton-list"><div className="fc-skeleton-row" /><div className="fc-skeleton-row" /></div>
          ) : recommendedJobs.length === 0 ? (
            <div className="fc-empty-state">
              <BriefcaseIcon className="fc-empty-icon" />
              <div className="fc-empty-title">No job recommendations</div>
              <div className="fc-empty-text">New opportunities will appear here.</div>
            </div>
          ) : (
            <div className="fc-job-list">
              {recommendedJobs.slice(0, 3).map((job, idx) => (
                <Link key={job.id || idx} to={job.id ? `/jobs/${job.id}` : '/jobs'} className="fc-job-row fc-clickable-row">
                  <div className="fc-job-info">
                    <div className="fc-job-title">{job.title || 'Open Position'}</div>
                    <div className="fc-job-meta">{job.company || 'ForgeCircle Partner'} · {job.location || 'Remote'}</div>
                  </div>
                  <span className="fc-status-pill fc-status-success">Open</span>
                </Link>
              ))}
            </div>
          )}
        </section>

        <section className="fc-content-card">
          <div className="fc-card-header">
            <h2>Campus Events</h2>
            <Link to="/events" className="fc-card-link">View all →</Link>
          </div>
          {loading ? (
            <div className="fc-skeleton-list"><div className="fc-skeleton-row" /><div className="fc-skeleton-row" /></div>
          ) : upcomingEvents.length === 0 ? (
            <div className="fc-empty-state">
              <ClockIcon className="fc-empty-icon" />
              <div className="fc-empty-title">No upcoming events</div>
              <div className="fc-empty-text">Check back soon for campus events.</div>
            </div>
          ) : (
            <div className="fc-event-list">
              {upcomingEvents.slice(0, 3).map((event, idx) => (
                <Link key={event.id || idx} to={event.id ? `/events/${event.id}` : '/events'} className="fc-event-row fc-clickable-row">
                  <div className="fc-event-date">
                    <div className="fc-event-month">{event.start_date ? new Date(event.start_date).toLocaleString('en-US', { month: 'short' }) : 'TBD'}</div>
                    <div className="fc-event-day">{event.start_date ? new Date(event.start_date).getDate() : '—'}</div>
                  </div>
                  <div className="fc-event-info">
                    <div className="fc-event-title">{event.title || 'Campus Event'}</div>
                    <div className="fc-event-meta">{event.start_date ? new Date(event.start_date).toLocaleDateString('en-US', { weekday: 'short', month: 'long', day: 'numeric' }) : 'Date TBD'}</div>
                  </div>
                </Link>
              ))}
            </div>
          )}
        </section>
      </div>
    </div>
  );
}
