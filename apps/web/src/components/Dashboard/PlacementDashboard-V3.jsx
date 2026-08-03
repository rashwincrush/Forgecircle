import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { usePermissions } from '../../hooks/usePermissions';
import { getDashboardSummaryForUser, getLatestActiveJob } from '../../api/dashboard';
import logger from '../../utils/logger';
import {
  BuildingOffice2Icon,
  RocketLaunchIcon,
  ChartBarIcon,
  ArrowUpIcon,
  MinusIcon,
  ExclamationCircleIcon,
} from '@heroicons/react/24/outline';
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
        logger.error('PlacementDashboardV3 summary error:', err);
        setError(err);
        // No toast — inline alert is the single error surface
      } finally {
        if (isMounted) setLoading(false);
      }
    }
    fetchSummary();
    return () => { isMounted = false; };
  }, [user?.id]);

  useEffect(() => {
    let isMounted = true;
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
    return () => { isMounted = false; };
  }, []);

  const counts = summary || {};

  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{`Welcome back, ${userName.split(' ')[0] || 'Placement'}`}</h1>
        <p>Placement drives, companies, and outcomes.</p>
      </header>
      {error && !loading && (
        <div className="fc-error-banner">
          <ExclamationCircleIcon className="fc-error-icon" />
          <span>Some dashboard data could not load. Please refresh.</span>
        </div>
      )}

      <section className="v3-stats-grid">
        <Link to="/admin/companies" className="v3-stat-card v3-stat-card-clickable">
          <div className="v3-stat-icon teal"><BuildingOffice2Icon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Companies</div>
            <div className="v3-stat-value">{loading ? '—' : (counts.total_companies ?? 0)}</div>
            <div className="v3-stat-change up"><ArrowUpIcon /> CRM</div>
          </div>
        </Link>
        <Link to="/admin/placement-drives" className="v3-stat-card v3-stat-card-clickable">
          <div className="v3-stat-icon purple"><RocketLaunchIcon /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">Active Drives</div>
            <div className="v3-stat-value">{loading ? '—' : (counts.active_drives ?? 0)}</div>
            <div className="v3-stat-change up"><ArrowUpIcon /> Running</div>
          </div>
        </Link>
        <Link to="/admin/placement-reports" className="v3-stat-card v3-stat-card-clickable">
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
        gridTemplateColumns: 'repeat(auto-fit, minmax(380px, 1fr))',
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
          gridTemplateColumns: 'repeat(auto-fit, minmax(380px, 1fr))',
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
          gridTemplateColumns: 'repeat(auto-fit, minmax(380px, 1fr))',
          gap: '20px',
          marginBottom: '20px',
        }}>
          <NIRFPlacementReport />
          <NAACAlumniOutcomeReport />
        </div>
      )}

      <div className="fc-dashboard-content">
        <section className="v3-card">
          <div className="v3-card-header"><h2>Placement Pipeline</h2></div>
          {loading ? (
            <div className="fc-skeleton-list"><div className="fc-skeleton-row" /><div className="fc-skeleton-row" /></div>
          ) : (counts.active_drives ?? 0) > 0 ? (
            <div className="fc-job-list">
              <Link to="/admin/placement-drives" className="fc-job-row fc-clickable-row">
                <div className="fc-job-info">
                  <div className="fc-job-title">{counts.active_drives} active drive{counts.active_drives === 1 ? '' : 's'}</div>
                  <div className="fc-job-meta">View and manage placement drives in progress</div>
                </div>
                <span className="fc-status-pill fc-status-success">Active</span>
              </Link>
            </div>
          ) : (
            <div className="fc-empty-state">
              <RocketLaunchIcon className="fc-empty-icon" />
              <div className="fc-empty-title">No active drives</div>
              <div className="fc-empty-text">Create a drive to start the placement cycle.</div>
              <Link
                to="/admin/placement-drives/new"
                className="mt-4 inline-flex items-center rounded-lg bg-ocean-600 px-4 py-2 text-sm font-semibold text-white hover:bg-ocean-700 transition-colors"
              >
                Create a Drive
              </Link>
            </div>
          )}
        </section>
      </div>
    </div>
  );
}
