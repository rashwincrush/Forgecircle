import React, { useEffect, useState, useRef } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { usePermissions } from '../../hooks/usePermissions';
import { getDashboardSummaryForUser, getLatestActiveJob } from '../../api/dashboard';
import logger from '../../utils/logger';
import {
  BuildingOffice2Icon,
  RocketLaunchIcon,
  ChartBarIcon,
  ArrowPathIcon,
  MinusIcon,
  ExclamationCircleIcon,
} from '@heroicons/react/24/outline';
import { autoCloseExpiredDrives } from '../../api/placementApi';
import PlacementFunnelChart from './PlacementFunnelChart';
import DepartmentPlacementReport from './DepartmentPlacementReport';
import JobPostingFunnel from './JobPostingFunnel';
import AlumniEngagementScore from './AlumniEngagementScore';
import CohortTrackingDashboard from './CohortTrackingDashboard';
import NIRFPlacementReport from './NIRFPlacementReport';
import NAACAlumniOutcomeReport from './NAACAlumniOutcomeReport';
import MentorshipEffectivenessReport from './MentorshipEffectivenessReport';
import './alumni-dashboard-v3.css';
import '../Layout/v3-unified-components.css';

export default function PlacementDashboardV3() {
  const { user, profile } = useAuth();
  const { hasPermission } = usePermissions();
  const userName = profile?.full_name || user?.email || 'Placement Officer';

  // Gate admin-only report components behind permission checks.
  // placement_officer lacks admin.console.access and mentorship.manage,
  // so these RPCs return 403 and cause error spam if rendered unconditionally.
  const canViewMentorshipReports = hasPermission('mentorship.manage');
  const canViewAlumniEngagement = hasPermission('directory.alumni.view');
  const canViewNirfNaac = hasPermission('placement_reports.view');

  const [summary, setSummary] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [defaultJobId, setDefaultJobId] = useState(null);
  const abortRef = useRef(null);

  useEffect(() => {
    let isMounted = true;
    // RA-FIX-E: Fire-and-forget auto-close expired drives as a fallback
    // for when pg_cron is unavailable or fails. Runs once on dashboard load.
    if (user?.id) autoCloseExpiredDrives();
    async function fetchSummary(attempt = 0) {
      if (!user?.id) return;
      if (attempt === 0) setLoading(true);
      setError(null);
      abortRef.current = new AbortController();
      try {
        const rpcPromise = getDashboardSummaryForUser(user.id);
        const timeoutPromise = new Promise((_, reject) => setTimeout(() => reject(new Error('timeout')), 8000));
        const data = await Promise.race([rpcPromise, timeoutPromise]);
        if (!isMounted) return;
        setSummary(data || {});
      } catch (err) {
        if (!isMounted) return;
        logger.error('PlacementDashboardV3 summary error (attempt ' + attempt + '):', err);
        if (attempt < 2) {
          // P1-1: exponential backoff retry
          setTimeout(() => fetchSummary(attempt + 1), 1000 * Math.pow(2, attempt));
          return;
        }
        setError(err);
      } finally {
        if (isMounted) setLoading(false);
      }
    }
    fetchSummary();
    return () => { isMounted = false; abortRef.current?.abort(); };
  }, [user?.id]);

  useEffect(() => {
    let isMounted = true;
    const abort = new AbortController();
    async function fetchDefaultJob() {
      try {
        const data = await getLatestActiveJob();
        if (!isMounted) return;
        if (data?.id && isMounted) setDefaultJobId(data.id);
      } catch (err) {
        if (!isMounted) return;
        logger.error('PlacementDashboardV3 default job error:', err);
      }
    }
    fetchDefaultJob();
    return () => { isMounted = false; abort.abort(); };
  }, []);

  const handleRetry = () => {
    setLoading(true);
    setError(null);
    // Re-trigger fetch by changing the dependency
    const event = new Event('retry-dashboard');
    window.dispatchEvent(event);
  };

  // P1-1: Listen for retry events
  useEffect(() => {
    const handler = () => {
      let isMounted = true;
      async function refetch() {
        if (!user?.id) return;
        setLoading(true);
        setError(null);
        try {
          const data = await getDashboardSummaryForUser(user.id);
          if (!isMounted) return;
          setSummary(data || {});
        } catch (err) {
          if (!isMounted) return;
          setError(err);
        } finally {
          if (isMounted) setLoading(false);
        }
      }
      refetch();
      return () => { isMounted = false; };
    };
    window.addEventListener('retry-dashboard', handler);
    return () => window.removeEventListener('retry-dashboard', handler);
  }, [user?.id]);

  const counts = summary || {};

  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{`Welcome back, ${userName.split(' ')[0] || 'Placement Officer'}`}</h1>
        <p>Track drives, manage companies, and monitor placement progress.</p>
      </header>
      {error && !loading && (
        <div className="fc-error-banner" role="alert" aria-live="assertive">
          <ExclamationCircleIcon className="fc-error-icon" />
          <span>Placement data unavailable. Check your connection or retry.</span>
          <button onClick={handleRetry} className="fc-error-retry-btn" style={{ marginLeft: '12px', background: 'transparent', border: '1px solid currentColor', borderRadius: '6px', padding: '4px 10px', cursor: 'pointer', fontSize: '13px', display: 'inline-flex', alignItems: 'center', gap: '4px' }} aria-label="Retry loading dashboard data">
            <ArrowPathIcon className="h-4 w-4" /> Retry
          </button>
        </div>
      )}

      <section className="v3-stats-grid" style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(280px, 1fr))', gap: '16px' }}>
        <Link to="/placement-staff/companies" className="v3-stat-card v3-stat-card-clickable" style={{ cursor: 'pointer' }}>
          <div className="v3-stat-icon teal"><BuildingOffice2Icon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Companies</div>
            <div className="v3-stat-value">{loading ? '—' : (counts.total_companies ?? 0)}</div>
            <div className="v3-stat-change neutral"><MinusIcon /> Total</div>
          </div>
        </Link>
        <Link to="/placement-staff/drives" className="v3-stat-card v3-stat-card-clickable" style={{ cursor: 'pointer' }}>
          <div className="v3-stat-icon purple"><RocketLaunchIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Active Drives</div>
            <div className="v3-stat-value">{loading ? '—' : (counts.active_drives ?? 0)}</div>
            <div className="v3-stat-change up"><ArrowPathIcon /> Running</div>
          </div>
        </Link>
        <Link to="/placement-staff/reports" className="v3-stat-card v3-stat-card-clickable" style={{ cursor: 'pointer' }}>
          <div className="v3-stat-icon amber"><ChartBarIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Outcomes</div>
            <div className="v3-stat-value">{loading ? '—' : (counts.placement_outcomes ?? 0)}</div>
            <div className="v3-stat-change neutral"><MinusIcon /> Recorded</div>
          </div>
        </Link>
      </section>

      {/* Feature H1 + H2: Placement funnel + department report */}
      <div style={{
        display: 'grid',
        gridTemplateColumns: 'repeat(auto-fit, minmax(320px, 1fr))',
        gap: '20px',
        marginBottom: '20px',
      }}>
        <PlacementFunnelChart />
        <DepartmentPlacementReport />
      </div>

      {/* Feature H4: Job posting funnel */}
      <div style={{ marginBottom: '20px' }}>
        <JobPostingFunnel jobId={defaultJobId} />
      </div>

      {/* Feature H3 + H5: Alumni engagement + cohort tracking */}
      {canViewAlumniEngagement && (
        <div style={{
          display: 'grid',
          gridTemplateColumns: 'repeat(auto-fit, minmax(320px, 1fr))',
          gap: '20px',
          marginBottom: '20px',
        }}>
          <AlumniEngagementScore />
          <CohortTrackingDashboard />
        </div>
      )}

      {/* Feature H6: Mentorship effectiveness */}
      {canViewMentorshipReports && (
        <div style={{ marginBottom: '20px' }}>
          <MentorshipEffectivenessReport />
        </div>
      )}

      {/* Feature M1 + M2: NIRF + NAAC accreditation reports */}
      {canViewNirfNaac && (
        <div style={{
          display: 'grid',
          gridTemplateColumns: 'repeat(auto-fit, minmax(320px, 1fr))',
          gap: '20px',
          marginBottom: '20px',
        }}>
          <NIRFPlacementReport />
          <NAACAlumniOutcomeReport />
        </div>
      )}

      {/* KIL-1: Removed redundant "Placement Pipeline" card — stat cards already provide navigation to drives */}
      {loading ? (
        <div className="fc-dashboard-content">
          <div className="v3-card">
            <div className="fc-skeleton-list"><div className="fc-skeleton-row" /><div className="fc-skeleton-row" /></div>
          </div>
        </div>
      ) : (counts.active_drives ?? 0) === 0 ? (
        <div className="fc-dashboard-content">
          <div className="v3-card">
            <div className="fc-empty-state">
              <RocketLaunchIcon className="fc-empty-icon" />
              <div className="fc-empty-title">No active drives</div>
              <div className="fc-empty-text">Create a drive to start the placement cycle.</div>
              <Link
                to="/placement-staff/drives/new"
                className="mt-4 inline-flex items-center rounded-lg bg-ocean-600 px-4 py-2 text-sm font-semibold text-white hover:bg-ocean-700 transition-colors"
              >
                Create a Drive
              </Link>
            </div>
          </div>
        </div>
      ) : null}
    </div>
  );
}
