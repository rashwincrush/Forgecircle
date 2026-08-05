import React, { useEffect, useMemo, useState, useCallback } from 'react';
import { getDataVerificationSnapshot } from '../../api/admin';
import { usePermissions } from '../../hooks/usePermissions';
import logger from '../../utils/logger';

const Section = ({ title, children, actions }) => (
  <div className="glass-card rounded-lg p-6">
    <div className="flex items-center justify-between mb-4">
      <h2 className="text-lg font-semibold text-gray-900">{title}</h2>
      {actions}
    </div>
    {children}
  </div>
);

const Table = ({ columns, rows, empty = 'No rows' }) => (
  <div className="overflow-x-auto">
    <table className="min-w-full divide-y divide-gray-200">
      <thead className="bg-gray-50">
        <tr>
          {columns.map((c) => (
            <th key={c.key} className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">{c.label}</th>
          ))}
        </tr>
      </thead>
      <tbody className="bg-white divide-y divide-gray-200">
        {rows.length === 0 ? (
          <tr><td className="px-4 py-3 text-sm text-gray-500" colSpan={columns.length}>{empty}</td></tr>
        ) : rows.map((r, idx) => (
          <tr key={idx}>
            {columns.map((c) => (
              <td key={c.key} className="px-4 py-2 text-sm text-gray-700">{c.render ? c.render(r) : String(r[c.key] ?? '')}</td>
            ))}
          </tr>
        ))}
      </tbody>
    </table>
  </div>
);

export default function DataVerificationDashboard() {
  const [loading, setLoading] = useState(false);
  const [jobs, setJobs] = useState([]);
  const [applications, setApplications] = useState([]);
  const [companies, setCompanies] = useState([]);
  const [error, setError] = useState(null);

  const fetchAll = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const { jobs, applications, companies } = await getDataVerificationSnapshot();
      setJobs(jobs);
      setApplications(applications);
      setCompanies(companies);
    } catch (e) {
      // P2 fix: Don't expose raw error strings to users
      setError('Unable to load data verification snapshot. Please try again.');
      logger.error('DataVerificationDashboard fetch error:', e);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => { fetchAll(); }, [fetchAll]);

  const companyMap = useMemo(() => {
    const m = new Map();
    companies.forEach(c => m.set(c.id, c));
    return m;
  }, [companies]);

  // Jobs checks
  const jobIssues = useMemo(() => {
    const now = Date.now();
    return jobs.map(j => {
      const urlFlags = [j.application_url, j.apply_url, j.external_url].filter(Boolean).length;
      const deadlineTs = j.deadline ? new Date(j.deadline).getTime() : null;
      return {
        id: j.id,
        title: j.title,
        created_by: j.created_by,
        posted_by: j.posted_by,
        company_id: j.company_id,
        company_owner: j.company_id ? (companyMap.get(j.company_id)?.created_by || null) : null,
        is_active: j.is_active,
        is_approved: j.is_approved,
        deadline: j.deadline,
        url_fields: urlFlags,
        missing_created_by: !j.created_by,
        url_exclusive_violation: urlFlags > 1,
        deadline_past_active_approved: Boolean(j.is_active && j.is_approved && deadlineTs && deadlineTs < now),
      };
    });
  }, [jobs, companyMap]);

  const jobIssueRows = useMemo(() => jobIssues.filter(i => i.missing_created_by || i.url_exclusive_violation || i.deadline_past_active_approved), [jobIssues]);

  // Applications checks (resume_url presence; best-effort join to job type)
  const jobById = useMemo(() => {
    const m = new Map();
    jobs.forEach(j => m.set(j.id, j));
    return m;
  }, [jobs]);

  const appIssues = useMemo(() => {
    return applications.map(a => {
      const j = jobById.get(a.job_id);
      const isQuick = j ? Boolean(j.application_url || j.apply_url || j.external_url) : null;
      const needsResume = (isQuick === false); // in-app requires resume
      return {
        id: a.id,
        job_id: a.job_id,
        applicant_id: a.applicant_id,
        status: a.status,
        resume_url: a.resume_url,
        resume_missing_for_inapp: needsResume && !a.resume_url,
        created_at: a.created_at,
      };
    });
  }, [applications, jobById]);

  const appIssueRows = useMemo(() => appIssues.filter(i => i.resume_missing_for_inapp), [appIssues]);

  // P1 fix: Defense-in-depth — verify admin role at component level
  const { isAdminLike } = usePermissions();
  if (!isAdminLike) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  // Build issue badges for a job row
  const renderJobIssues = (r) => {
    const badges = [];
    if (r.missing_created_by) badges.push(<span key="mc" className="inline-block px-2 py-0.5 text-xs rounded bg-red-100 text-red-700 mr-1">Missing created_by</span>);
    if (r.url_exclusive_violation) badges.push(<span key="uv" className="inline-block px-2 py-0.5 text-xs rounded bg-slate-100 text-slate-700 mr-1">&gt;1 URL set</span>);
    if (r.deadline_past_active_approved) badges.push(<span key="pd" className="inline-block px-2 py-0.5 text-xs rounded bg-slate-100 text-slate-700 mr-1">Past deadline</span>);
    return badges.length ? badges : <span className="text-xs text-gray-400">—</span>;
  };

  // Detail tooltip text for technical columns
  const renderJobDetail = (r) => {
    const parts = [];
    if (r.created_by) parts.push(`Created By: ${r.created_by}`);
    if (r.posted_by) parts.push(`Posted By: ${r.posted_by}`);
    if (r.company_id) parts.push(`Company: ${r.company_id}`);
    if (r.company_owner) parts.push(`Owner: ${r.company_owner}`);
    if (r.deadline) parts.push(`Deadline: ${r.deadline}`);
    if (r.url_fields != null) parts.push(`URL Fields: ${r.url_fields}`);
    return parts.join(' · ') || 'No additional details';
  };

  const StatusBadge = ({ value, label }) => (
    <span className={`inline-block px-2 py-0.5 text-xs rounded ${value ? 'bg-green-100 text-green-700' : 'bg-gray-100 text-gray-500'}`}>{label}</span>
  );

  return (
    <div className="space-y-6">
      <div className="glass-card rounded-lg p-6">
        <div className="flex items-center justify-between">
          <div>
            <h1 className="text-2xl font-bold text-gray-900">Admin: Data Verification</h1>
            <p className="text-gray-600">Read-only checks for Jobs, Applications, and Companies</p>
          </div>
          <button onClick={fetchAll} disabled={loading} className="btn-ocean px-4 py-2 rounded-lg">{loading ? 'Refreshing…' : 'Refresh'}</button>
        </div>
        {error && <div className="mt-3 p-3 rounded bg-red-50 text-red-700 border border-red-200 text-sm">{error}</div>}
        <div className="grid grid-cols-1 md:grid-cols-3 gap-4 mt-4">
          <div className="glass-card rounded-lg p-4 text-center">
            <div className="text-2xl font-bold text-ocean-600">{jobs.length}</div>
            <div className="text-sm text-gray-600">Jobs (sample)</div>
          </div>
          <div className="glass-card rounded-lg p-4 text-center">
            <div className="text-2xl font-bold text-purple-600">{applications.length}</div>
            <div className="text-sm text-gray-600">Applications (sample)</div>
          </div>
          <div className="glass-card rounded-lg p-4 text-center">
            <div className="text-2xl font-bold text-green-600">{companies.length}</div>
            <div className="text-sm text-gray-600">Companies (sample)</div>
          </div>
        </div>
      </div>

      {loading ? (
        <div className="space-y-3" role="status" aria-live="polite">
          {[...Array(5)].map((_, i) => (
            <div key={i} className="h-12 bg-gray-100 rounded-lg animate-pulse" />
          ))}
        </div>
      ) : (
        <>
          <Section title="Jobs: Issues">
            <Table
              columns={[
                { key: 'id', label: 'Job ID' },
                { key: 'title', label: 'Title', render: (r) => (
                  <span title={renderJobDetail(r)} className="cursor-help">{r.title || '—'}</span>
                ) },
                { key: 'issues', label: 'Issues', render: renderJobIssues },
                { key: 'is_active', label: 'Active', render: (r) => <StatusBadge value={r.is_active} label={r.is_active ? 'Yes' : 'No'} /> },
                { key: 'is_approved', label: 'Approved', render: (r) => <StatusBadge value={r.is_approved} label={r.is_approved ? 'Yes' : 'No'} /> },
                { key: 'action', label: 'Action', render: (r) => <a href={`/admin/jobs/${r.id}`} className="text-ocean-600 hover:underline text-xs">View</a> },
              ]}
              rows={jobIssueRows}
              empty="No issues detected in sampled jobs"
            />
          </Section>

          <Section title="Applications: Issues">
            <Table
              columns={[
                { key: 'id', label: 'Application ID' },
                { key: 'job_id', label: 'Job ID' },
                { key: 'applicant_id', label: 'Applicant' },
                { key: 'status', label: 'Status' },
                { key: 'resume_url', label: 'Resume URL' },
                { key: 'created_at', label: 'Applied' },
                { key: 'resume_missing_for_inapp', label: 'Missing resume (in-app)' },
              ]}
              rows={appIssueRows}
              empty="No issues detected in sampled applications"
            />
          </Section>

          <Section title="Companies (sample)">
            <Table
              columns={[
                { key: 'id', label: 'Company ID' },
                { key: 'name', label: 'Name' },
                { key: 'created_by', label: 'Created By' },
              ]}
              rows={companies}
              empty={<>No companies in sample<div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>Companies will appear here once records are created in the system.</div></>}
            />
          </Section>
        </>
      )}
    </div>
  );
}

