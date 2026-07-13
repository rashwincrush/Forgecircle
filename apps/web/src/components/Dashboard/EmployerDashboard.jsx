import React, { useState, useEffect, useRef, useCallback } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toFriendlyToast } from '../../utils/errors';
import { toast } from 'react-hot-toast';
import { ErrorBoundary } from '../shared/ErrorBoundary';
import { EmptyState, LoadingSpinner } from '../shared/ListStates';
import {
  BriefcaseIcon,
  UsersIcon,
  ClipboardDocumentCheckIcon,
  CalendarIcon,
  PlusIcon,
  ArrowRightIcon,
  BuildingOffice2Icon,
  UserCircleIcon,
  AcademicCapIcon,
} from '@heroicons/react/24/outline';

// ─── Stat Card ───
const StatCard = ({ icon: Icon, label, value, sublabel, accentColor }) => (
  <div className="fc-card p-5 flex items-start gap-4">
    <div
      className="w-11 h-11 rounded-xl flex items-center justify-center flex-shrink-0"
      style={{ background: accentColor + '20' }}
    >
      <Icon className="w-6 h-6" style={{ color: accentColor }} />
    </div>
    <div className="min-w-0">
      <p className="text-sm fc-muted">{label}</p>
      <p className="text-3xl font-bold fc-heading mt-1">{value}</p>
      <p className="text-xs fc-muted mt-1">{sublabel}</p>
    </div>
  </div>
);

// ─── Focus Banner ───
const FocusBanner = ({ pendingApprovals, applicantsNeedTriage, onReview }) => {
  if (!pendingApprovals && !applicantsNeedTriage) return null;
  return (
    <div
      className="fc-card p-6 flex items-start gap-4 border-l-4"
      style={{ borderLeftColor: 'var(--fc-primary, #0D9488)' }}
    >
      <div className="flex-1">
        <h2 className="text-xl font-bold fc-heading">Current focus</h2>
        <p className="text-sm fc-body mt-2">
          {pendingApprovals > 0 && `You have ${pendingApprovals} job${pendingApprovals > 1 ? 's' : ''} pending approval`}
          {pendingApprovals > 0 && applicantsNeedTriage > 0 && ' and '}
          {applicantsNeedTriage > 0 && `${applicantsNeedTriage} applicant${applicantsNeedTriage > 1 ? 's' : ''} need triage`}
          . Review now to keep your hiring pipeline moving.
        </p>
      </div>
      <button
        onClick={onReview}
        className="fc-btn-primary px-5 py-2 text-sm flex items-center gap-2 flex-shrink-0"
      >
        Review pending
        <ArrowRightIcon className="w-4 h-4" />
      </button>
    </div>
  );
};

// ─── Recent Applicants Row ───
const ApplicantRow = ({ applicant, onView }) => {
  const statusColors = {
    new: { bg: 'var(--fc-blue-soft, #DBEAFE)', text: 'var(--fc-blue-text, #1E40AF)' },
    submitted: { bg: 'var(--fc-blue-soft, #DBEAFE)', text: 'var(--fc-blue-text, #1E40AF)' },
    under_review: { bg: 'var(--fc-blue-soft, #DBEAFE)', text: 'var(--fc-blue-text, #1E40AF)' },
    shortlisted: { bg: 'var(--fc-accent-soft, #FEF3C7)', text: 'var(--fc-accent-text, #92400E)' },
    interviewing: { bg: 'var(--fc-success-soft, #DCFCE7)', text: 'var(--fc-success-text, #166534)' },
    offered: { bg: 'var(--fc-blue-soft, #DBEAFE)', text: 'var(--fc-blue-text, #1E40AF)' },
    hired: { bg: 'var(--fc-success-soft, #DCFCE7)', text: 'var(--fc-success-text, #166534)' },
    rejected: { bg: 'var(--fc-error-soft, #FEE2E2)', text: 'var(--fc-error-text, #991B1B)' },
  };
  const statusLabel = applicant.status?.replace(/_/g, ' ') || 'New';
  const colors = statusColors[applicant.status] || statusColors.new;
  const initials = (applicant.applicant_name || '?').charAt(0).toUpperCase();

  return (
    <div className="flex items-center gap-3 py-3 border-b border-[var(--fc-divider)] last:border-0">
      <div
        className="w-8 h-8 rounded-full flex items-center justify-center text-white text-xs font-bold flex-shrink-0"
        style={{ background: 'var(--fc-primary, #0D9488)' }}
      >
        {initials}
      </div>
      <div className="flex-1 min-w-0">
        <p className="text-sm font-semibold fc-heading truncate">
          {applicant.applicant_name || 'Unknown candidate'}
        </p>
        <p className="text-xs fc-muted">{applicant.job_title || 'Unknown position'}</p>
      </div>
      <span
        className="fc-pill flex-shrink-0"
        style={{ background: colors.bg, color: colors.text }}
      >
        {statusLabel}
      </span>
      <button
        onClick={() => onView(applicant)}
        className="text-sm font-semibold flex-shrink-0"
        style={{ color: 'var(--fc-primary, #0D9488)' }}
      >
        View
      </button>
    </div>
  );
};

// ─── Pipeline Stage Row ───
const PipelineStage = ({ stage, count, pct, color }) => (
  <div className="flex items-center gap-4 py-2.5 px-3 rounded-xl bg-[var(--fc-surface-soft)] mb-2">
    <span className="text-sm font-semibold fc-heading w-32 flex-shrink-0">{stage}</span>
    <span className="text-lg font-bold fc-heading w-12">{count}</span>
    <span className="text-xs fc-muted w-10">{pct}%</span>
    <div className="flex-1 h-2 rounded-full bg-[var(--fc-divider)] overflow-hidden">
      <div
        className="h-full rounded-full transition-all duration-500"
        style={{ width: `${Math.max(2, pct)}%`, background: color }}
      />
    </div>
  </div>
);

// ─── Quick Action Row ───
const QuickAction = ({ label, to, icon: Icon }) => (
  <Link
    to={to}
    className="flex items-center justify-between py-2.5 px-4 rounded-xl bg-[var(--fc-surface-soft)] hover:bg-[var(--fc-primary-soft)] transition-colors mb-2 group"
  >
    <span className="text-sm fc-body flex items-center gap-3">
      {Icon && <Icon className="w-5 h-5 fc-muted" />}
      {label}
    </span>
    <ArrowRightIcon className="w-4 h-4 fc-muted group-hover:text-[var(--fc-primary)] transition-colors" />
  </Link>
);

// ─── Upcoming Interview Row ───
const InterviewRow = ({ interview }) => (
  <div className="flex items-center gap-3 py-2 px-3 rounded-xl bg-[var(--fc-surface-soft)] mb-2">
    <span className="text-xs font-semibold flex-shrink-0" style={{ color: 'var(--fc-primary, #0D9488)' }}>
      {interview.time_label}
    </span>
    <span className="text-sm font-semibold fc-heading flex-1 truncate">
      {interview.candidate_name}
    </span>
    <span className="text-xs fc-muted hidden sm:block truncate">{interview.job_title}</span>
    <span
      className="fc-pill flex-shrink-0"
      style={{
        background: interview.type === 'Video' ? 'var(--fc-blue-soft, #DBEAFE)' : 'var(--fc-accent-soft, #FEF3C7)',
        color: interview.type === 'Video' ? 'var(--fc-blue-text, #1E40AF)' : 'var(--fc-accent-text, #92400E)',
      }}
    >
      {interview.type}
    </span>
  </div>
);

// ─── Main EmployerDashboard ───
const EmployerDashboard = () => {
  const { user, profile, isBlocked } = useAuth();
  const navigate = useNavigate();
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [stats, setStats] = useState({
    openJobs: 0,
    totalApplicants: 0,
    pendingApprovals: 0,
    interviewsScheduled: 0,
    placementJobs: 0,
  });
  const [recentApplicants, setRecentApplicants] = useState([]);
  const [pipeline, setPipeline] = useState([]);
  const [upcomingInterviews, setUpcomingInterviews] = useState([]);
  const isMountedRef = useRef(true);

  const employerId = user?.id;

  useEffect(() => {
    isMountedRef.current = true;
    return () => { isMountedRef.current = false; };
  }, []);

  const fetchDashboardData = useCallback(async () => {
    if (!employerId) return;
    setLoading(true);
    setError(null);

    // Jobs query — fetches jobs posted by this employer (include placement fields for visibility).
    // Wrapped in its own async IIFE so a failure here does not block the applications query.
    const jobsPromise = (async () => {
      const { data, error } = await supabase
        .from('jobs')
        .select('id, title, status, is_approved, created_at, placement_drive_id, placement_status, placement_visibility')
        .or(`posted_by.eq.${employerId},created_by.eq.${employerId},user_id.eq.${employerId}`)
        .order('created_at', { ascending: false });
      if (error) throw error;
      return data || [];
    })();

    // Applications query — fetches applications for this employer's jobs via an inner join on
    // job_id, filtered by the employer's columns. This makes it independent of the jobs query so
    // the two can run in parallel (previously the applications query waited on jobIds from jobs).
    // Note: profile joins may silently drop rows for unapproved applicants due to profiles RLS.
    // This is acceptable for dashboard stats — full applicant details are fetched via RPC in ManageJobApplications.
    const applicationsPromise = (async () => {
      const { data: apps, error: appsError } = await supabase
        .from('job_applications')
        .select('id, job_id, applicant_id, status, created_at, profiles:applicant_id(full_name, first_name, last_name), jobs:job_id!inner(title)')
        .or(`job_id.posted_by.eq.${employerId},job_id.created_by.eq.${employerId},job_id.user_id.eq.${employerId}`)
        .order('created_at', { ascending: false })
        .limit(50);
      if (appsError) {
        // Fallback: fetch without profile joins if RLS blocks the join
        logger.warn('EmployerDashboard: profile join failed, fetching without joins:', appsError);
        const { data: appsFallback, error: fallbackError } = await supabase
          .from('job_applications')
          .select('id, job_id, applicant_id, status, created_at, jobs:job_id!inner(title)')
          .or(`job_id.posted_by.eq.${employerId},job_id.created_by.eq.${employerId},job_id.user_id.eq.${employerId}`)
          .order('created_at', { ascending: false })
          .limit(50);
        if (fallbackError) throw fallbackError;
        return (appsFallback || []).map(a => ({ ...a, profiles: null, jobs: a.jobs || null }));
      }
      return apps || [];
    })();

    // Run both queries in parallel — one failing does not block the other.
    const [jobsResult, applicationsResult] = await Promise.allSettled([jobsPromise, applicationsPromise]);

    // Process jobs result (graceful fallback to empty list on failure)
    const allJobs = jobsResult.status === 'fulfilled' ? jobsResult.value : [];
    if (jobsResult.status === 'rejected') {
      logger.error('EmployerDashboard: jobs query failed:', jobsResult.reason);
    }

    // Process applications result (graceful fallback to empty list on failure)
    const applications = applicationsResult.status === 'fulfilled' ? applicationsResult.value : [];
    if (applicationsResult.status === 'rejected') {
      logger.error('EmployerDashboard: applications query failed:', applicationsResult.reason);
    }

    // If both queries failed, surface a user-facing error; otherwise render whatever loaded.
    const bothFailed = jobsResult.status === 'rejected' && applicationsResult.status === 'rejected';

    try {
      const openJobs = allJobs.filter(j => j.status === 'active' || j.status === 'open').length;
      const pendingApprovals = allJobs.filter(j => j.is_approved === false || j.status === 'pending').length;

      // Count jobs assigned to placement drives
      const placementJobs = allJobs.filter(j => j.placement_drive_id !== null);
      const placementCount = placementJobs.length;

      const totalApplicants = applications.length;
      const needTriage = applications.filter(a => a.status === 'submitted' || a.status === 'new').length;
      const interviewsScheduled = applications.filter(a => a.status === 'interviewing').length;

      // Build recent applicants list (latest 5)
      const recent = applications.slice(0, 5).map(a => ({
        id: a.id,
        applicant_name: a.profiles?.full_name ||
          [a.profiles?.first_name, a.profiles?.last_name].filter(Boolean).join(' ') ||
          'Candidate',
        job_title: a.jobs?.title || 'Unknown position',
        status: a.status || 'new',
      }));

      // Build pipeline counts
      const stageMap = {
        submitted: 'Submitted',
        under_review: 'Under Review',
        shortlisted: 'Shortlisted',
        interviewing: 'Interviewing',
        offered: 'Offered',
        hired: 'Hired',
      };
      const stageColors = {
        submitted: 'var(--fc-blue, #2563EB)',
        under_review: 'var(--fc-blue, #2563EB)',
        shortlisted: 'var(--fc-accent, #F59E0B)',
        interviewing: 'var(--fc-success, #16A34A)',
        offered: 'var(--fc-blue, #2563EB)',
        hired: 'var(--fc-success, #16A34A)',
      };
      const pipelineData = Object.entries(stageMap).map(([key, label]) => {
        const count = applications.filter(a => a.status === key).length;
        const pct = totalApplicants > 0 ? Math.round((count / totalApplicants) * 100) : 0;
        return { stage: label, key, count, pct, color: stageColors[key] };
      });

      // Fetch upcoming interviews (applications in interviewing status)
      const upcoming = applications
        .filter(a => a.status === 'interviewing')
        .slice(0, 3)
        .map(a => ({
          candidate_name: a.profiles?.full_name ||
            [a.profiles?.first_name, a.profiles?.last_name].filter(Boolean).join(' ') ||
            'Candidate',
          job_title: a.jobs?.title || 'Unknown position',
          time_label: 'In Progress',
          type: 'Pending',
        }));

      if (isMountedRef.current) {
        if (bothFailed) {
          // Both queries failed — surface a user-facing error so the EmptyState retry UI shows.
          const err = jobsResult.reason || applicationsResult.reason;
          setError(err);
          toFriendlyToast(toast, err, 'Failed to load dashboard data.');
        } else {
          setStats({ openJobs, totalApplicants, pendingApprovals, interviewsScheduled, placementJobs: placementCount });
          setRecentApplicants(recent);
          setPipeline(pipelineData);
          setUpcomingInterviews(upcoming);
        }
      }
    } catch (err) {
      logger.error('EmployerDashboard: Failed to process dashboard data:', err);
      if (isMountedRef.current) {
        setError(err);
        toFriendlyToast(toast, err, 'Failed to load dashboard data.');
      }
    } finally {
      if (isMountedRef.current) setLoading(false);
    }
  }, [employerId]);

  useEffect(() => {
    fetchDashboardData();
  }, [fetchDashboardData]);

  const userName = profile?.full_name ||
    [profile?.first_name, profile?.last_name].filter(Boolean).join(' ') ||
    user?.user_metadata?.full_name ||
    user?.email?.split('@')[0] ||
    'there';

  if (loading) return <LoadingSpinner message="Loading employer dashboard..." />;

  if (error && stats.openJobs === 0 && recentApplicants.length === 0) {
    return (
      <ErrorBoundary>
        <div className="max-w-7xl mx-auto px-4 py-6">
          <EmptyState
            title="Failed to load dashboard"
            description="We couldn't load your employer dashboard data. Please try again, or if the problem persists, contact support."
            actionLabel="Try Again"
            onAction={fetchDashboardData}
          />
        </div>
      </ErrorBoundary>
    );
  }

  if (isBlocked) {
    return (
      <div className="flex items-center justify-center min-h-[50vh] px-4">
        <div className="text-center max-w-md">
          <h2 className="text-lg font-semibold text-gray-900 mb-2">Access restricted</h2>
          <p className="text-sm text-gray-500">Your account is currently restricted. Please contact an administrator for assistance.</p>
        </div>
      </div>
    );
  }

  return (
    <ErrorBoundary>
      <div className="max-w-7xl mx-auto px-4 py-6" role="main" aria-label="Employer dashboard">
        <a href="#dashboard-main" className="skip-link">Skip to main content</a>
        {/* Breadcrumb */}
        <p className="text-sm fc-muted mb-2">Employer Dashboard</p>

        {/* Welcome header */}
        <h1 className="text-3xl sm:text-4xl font-bold fc-heading tracking-tight">
          Welcome back, {userName.split(' ')[0]}
        </h1>
        <p className="text-base fc-body mt-2">
          Here's your hiring snapshot for today, {new Date().toLocaleDateString('en-US', { month: 'long', day: 'numeric', year: 'numeric' })}.
        </p>

        {/* Focus banner */}
        <div className="mt-6">
          <FocusBanner
            pendingApprovals={stats.pendingApprovals}
            applicantsNeedTriage={stats.totalApplicants}
            onReview={() => navigate('/jobs/applicants')}
          />
        </div>

        {/* Stat cards */}
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 mt-6" id="dashboard-main">
          <StatCard
            icon={BriefcaseIcon}
            label="Open jobs"
            value={stats.openJobs}
            sublabel="Across all positions"
            accentColor="var(--fc-primary, #0D9488)"
          />
          <StatCard
            icon={UsersIcon}
            label="Applicants"
            value={stats.totalApplicants}
            sublabel="Total received"
            accentColor="var(--fc-blue, #2563EB)"
          />
          <StatCard
            icon={ClipboardDocumentCheckIcon}
            label="Pending approvals"
            value={stats.pendingApprovals}
            sublabel="Jobs awaiting review"
            accentColor="var(--fc-accent, #F59E0B)"
          />
          <StatCard
            icon={CalendarIcon}
            label="In Interviews"
            value={stats.interviewsScheduled}
            sublabel="Candidates in interview stage"
            accentColor="var(--fc-primary-hover, #0F766E)"
          />
        </div>

        {/* Placement info banner — show if any jobs are assigned to placement drives */}
        {stats.placementJobs > 0 && (
          <div className="fc-card p-4 mt-6 flex items-center gap-4 border-l-4" style={{ borderLeftColor: 'var(--fc-accent, #F59E0B)' }}>
            <AcademicCapIcon className="w-6 h-6 flex-shrink-0" style={{ color: 'var(--fc-accent, #F59E0B)' }} />
            <div className="flex-1">
              <p className="text-sm font-semibold fc-heading">Placement Drive Activity</p>
              <p className="text-xs fc-muted mt-1">
                {stats.placementJobs} of your job{stats.placementJobs > 1 ? 's are' : ' is'} assigned to a campus placement drive. Placement officers can track applicant progress through placement stages.
              </p>
            </div>
          </div>
        )}

        {/* Two-column: Recent Applicants + Hiring Pipeline */}
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-6 mt-6">
          {/* Recent Applicants */}
          <div className="fc-card p-6">
            <div className="flex items-center justify-between mb-4">
              <h2 className="text-xl font-bold fc-heading">Recent Applicants</h2>
              <Link
                to="/jobs/applicants"
                className="text-sm font-semibold hover:underline"
                style={{ color: 'var(--fc-primary, #0D9488)' }}
              >
                View all
              </Link>
            </div>
            <p className="text-sm fc-muted mb-4">Latest candidates across all open positions</p>
            {recentApplicants.length === 0 ? (
              <EmptyState
                iconType="jobs"
                title="No applications received yet"
                description="Once you post a job, applications will appear here. Get started by posting your first job."
                actionLabel="Post a Job"
                onAction={() => navigate('/jobs/post')}
              />
            ) : (
              <div>
                {recentApplicants.map(app => (
                  <ApplicantRow
                    key={app.id}
                    applicant={app}
                    onView={() => navigate('/jobs/applicants')}
                  />
                ))}
              </div>
            )}
          </div>

          {/* Hiring Pipeline */}
          <div className="fc-card p-6">
            <div className="flex items-center justify-between mb-4">
              <h2 className="text-xl font-bold fc-heading">Hiring Pipeline</h2>
              <Link
                to="/jobs/applicants"
                className="text-sm font-semibold hover:underline"
                style={{ color: 'var(--fc-primary, #0D9488)' }}
              >
                View all
              </Link>
            </div>
            <p className="text-sm fc-muted mb-4">Funnel across all active job postings</p>
            {pipeline.length === 0 || stats.totalApplicants === 0 ? (
              <EmptyState
                iconType="jobs"
                title="No pipeline data yet"
                description="Post your first job to start receiving applications and see your hiring funnel here."
                actionLabel="Post a Job"
                onAction={() => navigate('/jobs/post')}
              />
            ) : (
              <div>
                {pipeline.map(stage => (
                  <PipelineStage
                    key={stage.key}
                    stage={stage.stage}
                    count={stage.count}
                    pct={stage.pct}
                    color={stage.color}
                  />
                ))}
              </div>
            )}
          </div>
        </div>

        {/* Two-column: Quick Actions + Upcoming Interviews */}
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-6 mt-6">
          {/* Quick Actions */}
          <div className="fc-card p-6">
            <h2 className="text-xl font-bold fc-heading mb-4">Quick Actions</h2>
            <QuickAction label="Post a new job" to="/jobs/post" icon={PlusIcon} />
            <QuickAction label="Review applicants" to="/jobs/applicants" icon={UsersIcon} />
            <QuickAction label="Edit company profile" to="/company" icon={BuildingOffice2Icon} />
            <QuickAction label="Manage job postings" to="/jobs/manage" icon={ClipboardDocumentCheckIcon} />
            <QuickAction label="My profile" to="/profile" icon={UserCircleIcon} />
          </div>

          {/* Candidates in Interview Stage */}
          <div className="fc-card p-6">
            <h2 className="text-xl font-bold fc-heading mb-4">In Interview Stage</h2>
            <p className="text-sm fc-muted mb-4">Candidates currently in the interview pipeline stage</p>
            {upcomingInterviews.length === 0 ? (
              <EmptyState
                iconType="events"
                title="No candidates in interview stage"
                description="Move candidates to the Interview stage in your applicant pipeline to track them here. Post a job to start receiving applications."
                actionLabel="View Pipeline"
                onAction={() => navigate('/jobs/applicants')}
              />
            ) : (
              <div>
                {upcomingInterviews.map((iv, idx) => (
                  <InterviewRow key={idx} interview={iv} />
                ))}
              </div>
            )}
          </div>
        </div>
      </div>
    </ErrorBoundary>
  );
};

export default EmployerDashboard;
