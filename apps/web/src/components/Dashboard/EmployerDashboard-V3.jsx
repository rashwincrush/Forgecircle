import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';
import {
  BuildingOffice2Icon,
  BriefcaseIcon,
  UsersIcon,
  ArrowUpIcon,
  MinusIcon,
  CheckCircleIcon,
  ExclamationCircleIcon,
} from '@heroicons/react/24/outline';
import './alumni-dashboard-v3.css';
import '../Layout/v3-unified-components.css';

export default function EmployerDashboardV3() {
  const { user, profile } = useAuth();
  const userName = profile?.full_name || user?.email || 'Employer';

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
        logger.error('EmployerDashboardV3 summary error:', err);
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
  const roleData = summary?.role_data || {};
  const hasCompanyProfile = roleData.has_company_profile === true;

  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{`Welcome back, ${userName.split(' ')[0] || 'Employer'}`}</h1>
        <p>Manage your company profile, jobs, and applicants.</p>
      </header>
      {error && !loading && (
        <div className="fc-error-banner">
          <ExclamationCircleIcon className="fc-error-icon" />
          <span>Some dashboard data could not load. Please refresh.</span>
        </div>
      )}

      <section className="v3-stats-grid">
        <div className="v3-stat-card">
          <div className="v3-stat-icon teal"><BuildingOffice2Icon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Company Profile</div>
            <div className="v3-stat-value">{loading ? '—' : (hasCompanyProfile ? 'Live' : 'Not Set Up')}</div>
            <div className={`v3-stat-change ${hasCompanyProfile ? 'up' : 'neutral'}`}>
              {hasCompanyProfile ? <><ArrowUpIcon /> Public</> : <><MinusIcon /> Set up needed</>}
            </div>
          </div>
        </div>
        <div className="v3-stat-card">
          <div className="v3-stat-icon purple"><BriefcaseIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Active Postings</div>
            <div className="v3-stat-value">{loading ? '—' : (counts.active_jobs ?? 0)}</div>
            <div className="v3-stat-change neutral"><MinusIcon /> Open</div>
          </div>
        </div>
        <div className="v3-stat-card">
          <div className="v3-stat-icon amber"><UsersIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Applicants</div>
            <div className="v3-stat-value">{loading ? '—' : (counts.job_applications ?? 0)}</div>
            <div className="v3-stat-change up"><ArrowUpIcon /> Review</div>
          </div>
        </div>
      </section>

      <div className="fc-dashboard-content">
        <section className="v3-card">
          <div className="v3-card-header"><h2>Quick Actions</h2></div>
          <div className="fc-empty-state">
            <CheckCircleIcon className="fc-empty-icon" />
            <div className="fc-empty-title">Post a job</div>
            <div className="fc-empty-text">Reach alumni and students with new opportunities.</div>
            <Link
              to="/jobs/post"
              className="mt-4 inline-flex items-center rounded-lg bg-ocean-600 px-4 py-2 text-sm font-semibold text-white hover:bg-ocean-700 transition-colors"
            >
              Post a Job
            </Link>
          </div>
        </section>
      </div>
    </div>
  );
}
