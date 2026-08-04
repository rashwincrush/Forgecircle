/**
 * AdminCompanyDetailPage — Company 360 detail view
 * ForgeRouter V4 Phase 1 / Design System Refresh
 *
 * Frontend-only redesign. Uses existing backend tables + RLS.
 * No schema, RPC, or migration changes.
 */

import React, { useEffect, useState, useMemo, useCallback } from 'react';
import { useParams, Link } from 'react-router-dom';
import {
  BuildingOffice2Icon,
  GlobeAltIcon,
  LinkIcon,
  MapPinIcon,
  UserIcon,
  PencilIcon,
  ClipboardDocumentListIcon,
  Squares2X2Icon,
  BriefcaseIcon,
  UsersIcon,
  CalendarDaysIcon,
  EyeIcon,
  EyeSlashIcon,
  ArrowTopRightOnSquareIcon,
  ClockIcon,
} from '@heroicons/react/24/outline';
import {
  fetchCompanyForCrm,
  fetchAdminProfiles,
  fetchDrivesForCompany,
  fetchJobsForCompany,
  fetchTeamMembersForCompany,
  updateCompanyCrm,
  fetchPlacementAuditTrail,
  fetchUserActivityLogs,
} from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';
import { Button } from '../../../components/ui/button';
import SafeLink from '../../shared/SafeLink';
import {
  Card,
  CardHeader,
  CardTitle,
  CardDescription,
  CardContent,
} from '../../../components/ui/card';
import {
  AdminPageHeader,
  StatusBadge,
  DetailField,
  EmptyState,
  StatCard,
} from './shared';
import { usePermissions } from '../../../hooks/usePermissions';

const TABS = [
  { key: 'overview', label: 'Overview', icon: ClipboardDocumentListIcon },
  { key: 'drives', label: 'Drives', icon: Squares2X2Icon },
  { key: 'jobs', label: 'Jobs', icon: BriefcaseIcon },
  { key: 'team', label: 'Team', icon: UsersIcon },
  { key: 'notes', label: 'Notes', icon: CalendarDaysIcon },
  { key: 'activity', label: 'Activity', icon: ClockIcon },
];

function formatDate(dateStr) {
  if (!dateStr) return '—';
  const d = new Date(dateStr);
  if (isNaN(d.getTime())) return '—';
  return d.toLocaleDateString('en-US', { year: 'numeric', month: 'short', day: 'numeric' });
}

function formatRelative(dateStr) {
  if (!dateStr) return '—';
  const d = new Date(dateStr);
  if (isNaN(d.getTime())) return '—';
  const now = new Date();
  const diffMs = now - d;
  const diffDays = Math.floor(diffMs / (1000 * 60 * 60 * 24));
  if (diffDays === 0) return 'Today';
  if (diffDays === 1) return 'Yesterday';
  if (diffDays < 7) return `${diffDays} days ago`;
  if (diffDays < 30) return `${Math.floor(diffDays / 7)} weeks ago`;
  if (diffDays < 365) return `${Math.floor(diffDays / 30)} months ago`;
  return `${Math.floor(diffDays / 365)} years ago`;
}

function CompanyLogo({ company, size = 'h-16 w-16' }) {
  const [imgError, setImgError] = useState(false);
  if (company.logo_url && !imgError) {
    return (
      <img
        src={company.logo_url}
        alt={company.name}
        onError={() => setImgError(true)}
        className={`${size} rounded-xl object-cover border border-gray-200 flex-shrink-0`}
      />
    );
  }
  return (
    <div className={`${size} rounded-xl bg-gradient-to-br from-ocean-100 to-ocean-200 flex items-center justify-center flex-shrink-0 border border-gray-200`}>
      <BuildingOffice2Icon className="h-8 w-8 text-ocean-600" />
    </div>
  );
}

export default function AdminCompanyDetailPage() {
  const { id } = useParams();
  const [company, setCompany] = useState(null);
  const [owners, setOwners] = useState([]);
  const [drives, setDrives] = useState([]);
  const [jobs, setJobs] = useState([]);
  const [team, setTeam] = useState([]);
  const [loading, setLoading] = useState(true);
  const [activeTab, setActiveTab] = useState('overview');
  const [editingNotes, setEditingNotes] = useState(false);
  const [notesDraft, setNotesDraft] = useState('');
  const [savingNotes, setSavingNotes] = useState(false);
  const [togglingPublic, setTogglingPublic] = useState(false);
  const [activity, setActivity] = useState([]);
  const [activityLoading, setActivityLoading] = useState(false);
  const { showError, showSuccess } = useNotification();

  useEffect(() => {
    const load = async () => {
      setLoading(true);
      const [companyRes, ownersRes, drivesRes, jobsRes, teamRes] = await Promise.all([
        fetchCompanyForCrm(id),
        fetchAdminProfiles(),
        fetchDrivesForCompany(id),
        fetchJobsForCompany(id),
        fetchTeamMembersForCompany(id),
      ]);

      if (companyRes.error) {
        showError('Failed to load company');
      } else {
        setCompany(companyRes.data);
        setNotesDraft(companyRes.data?.notes || '');
      }
      if (!ownersRes.error) setOwners(ownersRes.data || []);
      if (!drivesRes.error) setDrives(drivesRes.data || []);
      if (!jobsRes.error) setJobs(jobsRes.data || []);
      if (!teamRes.error) setTeam(teamRes.data || []);
      setLoading(false);
    };
    load();
  }, [id, showError]);

  const ownerMap = useMemo(() => {
    const map = {};
    owners.forEach((o) => { map[o.id] = o; });
    return map;
  }, [owners]);

  const owner = company?.placement_owner_id ? ownerMap[company.placement_owner_id] : null;
  const createdBy = company?.created_by ? ownerMap[company.created_by] : null;

  const activeDrives = useMemo(() => drives.filter((d) => d.status === 'open' && !d.is_deleted), [drives]);
  const activeJobs = useMemo(() => jobs.filter((j) => j.is_active && j.status === 'active'), [jobs]);

  const handleSaveNotes = useCallback(async () => {
    setSavingNotes(true);
    const { error } = await updateCompanyCrm(id, { notes: notesDraft || null });
    setSavingNotes(false);
    if (error) {
      showError('Failed to save notes');
    } else {
      setCompany((prev) => ({ ...prev, notes: notesDraft || null }));
      setEditingNotes(false);
      showSuccess('Notes saved');
    }
  }, [id, notesDraft, showError, showSuccess]);

  const handleTogglePublic = useCallback(async () => {
    setTogglingPublic(true);
    const newValue = !company.is_public;
    const { error } = await updateCompanyCrm(id, { is_public: newValue });
    setTogglingPublic(false);
    if (error) {
      showError('Failed to update visibility');
    } else {
      setCompany((prev) => ({ ...prev, is_public: newValue }));
      showSuccess(newValue ? 'Company is now public' : 'Company is now private');
    }
  }, [id, company, showError, showSuccess]);

  const loadActivity = useCallback(async () => {
    setActivityLoading(true);
    try {
      // Fetch company-specific audit events from activity_events (logged by trigger)
      const { data: auditData } = await fetchPlacementAuditTrail('company', id, 20);
      // Also fetch from user_activity_logs for any older entries
      const { data: legacyData } = await fetchUserActivityLogs(id, 20);

      // Merge: map audit events to a common shape, then combine with legacy
      const auditRows = (auditData || []).map(e => ({
        action: e.action_code,
        meta: { ...e.new_values, ...e.metadata, old_values: e.old_values },
        route: null,
        created_at: e.created_at,
        user_id: e.actor_id,
        actor_name: e.actor?.full_name || e.actor?.email || 'System',
        action_label: e.action_label,
      }));
      const legacyRows = (legacyData || []).map(e => ({
        ...e,
        actor_name: null,
        action_label: null,
      }));
      // Combine and sort by created_at desc
      const combined = [...auditRows, ...legacyRows]
        .sort((a, b) => new Date(b.created_at) - new Date(a.created_at))
        .slice(0, 20);
      setActivity(combined);
    } catch {
      setActivity([]);
    } finally {
      setActivityLoading(false);
    }
  }, [id]);

  useEffect(() => {
    if (activeTab === 'activity') {
      loadActivity();
    }
  }, [activeTab, loadActivity]);

  // RCA-A3 fix: Defense-in-depth — verify placement staff role at component level.
  // Placement officers are NOT admins — check isPlacementStaff, not isAdminLike.
  const { isPlacementStaff } = usePermissions();
  if (!isPlacementStaff) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
      </div>
    );
  }

  if (!company) {
    return (
      <div className="container mx-auto p-4">
        <EmptyState
          title="Company not found"
          description="The company you are looking for does not exist or has been removed."
          action={
            <Button asChild variant="outline">
              <Link to="/placement-staff/companies">Back to companies</Link>
            </Button>
          }
        />
      </div>
    );
  }

  const hasWebsite = Boolean(company.website);
  const hasLinkedIn = Boolean(company.linkedin_url);
  const hasLocation = Boolean(company.location);

  return (
    <div className="container mx-auto p-4 space-y-6">
      <AdminPageHeader
        title={company.name}
        subtitle={company.industry || 'No industry listed'}
        backTo="/placement-staff/companies"
        backLabel="Back to companies"
        actions={
          <div className="flex flex-wrap gap-2">
            <Button asChild variant="outline">
              <Link to={`/placement-staff/companies/${id}/edit`}>
                <PencilIcon className="w-4 h-4 mr-1" />
                Edit CRM
              </Link>
            </Button>
          </div>
        }
      />

      {/* Header Banner */}
      <Card className="overflow-hidden">
        <CardContent className="p-6">
          <div className="flex flex-col sm:flex-row items-start gap-4">
            <CompanyLogo company={company} />
            <div className="flex-1 min-w-0 space-y-2">
              <div className="flex flex-wrap items-center gap-2">
                <h2 className="text-xl font-bold text-gray-900">{company.name}</h2>
                <StatusBadge status={company.verification_status || 'pending'} />
                <StatusBadge status={company.relationship_status || 'prospect'} />
              </div>
              <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-sm text-gray-500">
                {company.industry && <span>{company.industry}</span>}
                {hasLocation && (
                  <span className="inline-flex items-center gap-1">
                    <MapPinIcon className="h-4 w-4" />
                    {company.location}
                  </span>
                )}
                {hasWebsite && (
                  <SafeLink href={company.website} target="_blank" rel="noopener noreferrer" className="inline-flex items-center gap-1 text-ocean-600 hover:text-ocean-700 hover:underline">
                    <GlobeAltIcon className="h-4 w-4" />
                    <span className="max-w-[200px] truncate">Website</span>
                    <ArrowTopRightOnSquareIcon className="h-3 w-3" />
                  </SafeLink>
                )}
                {hasLinkedIn && (
                  <SafeLink href={company.linkedin_url} target="_blank" rel="noopener noreferrer" className="inline-flex items-center gap-1 text-ocean-600 hover:text-ocean-700 hover:underline">
                    <LinkIcon className="h-4 w-4" />
                    <span>LinkedIn</span>
                    <ArrowTopRightOnSquareIcon className="h-3 w-3" />
                  </SafeLink>
                )}
              </div>
              <div className="flex items-center gap-2 text-sm">
                <UserIcon className="h-4 w-4 text-gray-400" />
                {owner ? (
                  <span className="text-gray-700">{owner.full_name || owner.email}</span>
                ) : (
                  <span className="text-gray-400 italic">Unassigned</span>
                )}
              </div>
            </div>
          </div>
        </CardContent>
      </Card>

      {/* KPI Cards */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <StatCard
          label="Drives"
          value={drives.length}
          trend={activeDrives.length > 0 ? { positive: true, label: `${activeDrives.length} open` } : { positive: false, label: 'No open drives' }}
          icon={<Squares2X2Icon className="h-6 w-6" />}
        />
        <StatCard
          label="Jobs"
          value={jobs.length}
          trend={activeJobs.length > 0 ? { positive: true, label: `${activeJobs.length} active` } : { positive: false, label: 'No active jobs' }}
          icon={<BriefcaseIcon className="h-6 w-6" />}
        />
        <StatCard
          label="Team Members"
          value={team.length}
          trend={team.length > 0 ? { positive: true, label: `${team.filter((t) => t.is_active).length} active` } : { positive: false, label: 'No team' }}
          icon={<UsersIcon className="h-6 w-6" />}
        />
        <StatCard
          label="Visibility"
          value={company.is_public ? 'Public' : 'Private'}
          icon={company.is_public ? <EyeIcon className="h-6 w-6" /> : <EyeSlashIcon className="h-6 w-6" />}
        />
      </div>

      {/* Main Content + Sidebar */}
      <div className="flex flex-col lg:flex-row gap-6">
        {/* Main Content with Tabs */}
        <div className="flex-1 min-w-0 space-y-6">
          {/* Tab Bar */}
          <div className="border-b border-gray-200">
            <nav className="flex flex-wrap gap-1" aria-label="Tabs">
              {TABS.map((tab) => {
                const Icon = tab.icon;
                const isActive = activeTab === tab.key;
                const count = tab.key === 'drives' ? drives.length : tab.key === 'jobs' ? jobs.length : tab.key === 'team' ? team.length : null;
                return (
                  <button
                    key={tab.key}
                    role="tab"
                    aria-selected={isActive}
                    aria-controls={`panel-${tab.key}`}
                    id={`tab-${tab.key}`}
                    data-testid={`company-${tab.key}-tab`}
                    onClick={() => setActiveTab(tab.key)}
                    className={`inline-flex items-center gap-1.5 px-4 py-2.5 min-h-[44px] text-sm font-medium border-b-2 transition-colors ${
                      isActive
                        ? 'border-ocean-500 text-ocean-600'
                        : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
                    }`}
                    aria-current={isActive ? 'page' : undefined}
                  >
                    <Icon className="h-4 w-4" />
                    {tab.label}
                    {count !== null && (
                      <span className={`text-xs px-1.5 py-0.5 rounded-full ${isActive ? 'bg-ocean-100 text-ocean-700' : 'bg-gray-100 text-gray-500'}`}>
                        {count}
                      </span>
                    )}
                  </button>
                );
              })}
            </nav>
          </div>

          {/* Tab Content Panel */}
          <div role="tabpanel" id={`panel-${activeTab}`} aria-labelledby={`tab-${activeTab}`}>

          {/* Overview Tab */}
          {activeTab === 'overview' && (
            <Card>
              <CardHeader>
                <CardTitle className="flex items-center gap-2">
                  <BuildingOffice2Icon className="w-5 h-5 text-ocean-500" />
                  Company Overview
                </CardTitle>
                <CardDescription>
                  CRM details and verification status for {company.name}.
                </CardDescription>
              </CardHeader>
              <CardContent>
                <dl className="grid grid-cols-1 sm:grid-cols-2 gap-6">
                  <DetailField label="Company Name" value={company.name} />
                  <DetailField label="Industry" value={company.industry} />
                  <DetailField
                    label="Verification Status"
                    value={<StatusBadge status={company.verification_status || 'pending'} />}
                  />
                  <DetailField
                    label="Relationship Status"
                    value={<StatusBadge status={company.relationship_status || 'prospect'} />}
                  />
                  <DetailField
                    label="Placement Owner"
                    value={
                      owner ? (
                        <div className="flex items-center gap-2">
                          <UserIcon className="w-4 h-4 text-gray-400" />
                          <span>{owner.full_name || owner.email}</span>
                          {owner.role && (
                            <span className="text-xs text-gray-400">({owner.role})</span>
                          )}
                        </div>
                      ) : (
                        <span className="inline-flex items-center gap-2 text-gray-500">
                          <UserIcon className="w-4 h-4" />
                          Unassigned
                        </span>
                      )
                    }
                  />
                  <DetailField
                    label="Location"
                    value={
                      hasLocation ? (
                        <div className="flex items-center gap-2">
                          <MapPinIcon className="w-4 h-4 text-gray-400" />
                          <span>{company.location}</span>
                        </div>
                      ) : null
                    }
                  />
                  <DetailField
                    label="Website"
                    value={
                      hasWebsite ? (
                        <SafeLink href={company.website} target="_blank" rel="noopener noreferrer" className="inline-flex items-center gap-2 text-ocean-600 hover:text-ocean-700 hover:underline">
                          <GlobeAltIcon className="w-4 h-4" />
                          <span className="truncate">{company.website}</span>
                        </SafeLink>
                      ) : null
                    }
                  />
                  <DetailField
                    label="LinkedIn"
                    value={
                      hasLinkedIn ? (
                        <SafeLink href={company.linkedin_url} target="_blank" rel="noopener noreferrer" className="inline-flex items-center gap-2 text-ocean-600 hover:text-ocean-700 hover:underline">
                          <LinkIcon className="w-4 h-4" />
                          <span className="truncate">{company.linkedin_url}</span>
                        </SafeLink>
                      ) : null
                    }
                  />
                  <DetailField label="Created" value={formatDate(company.created_at)} />
                  <DetailField label="Last Updated" value={`${formatDate(company.updated_at)} (${formatRelative(company.updated_at)})`} />
                  <DetailField
                    label="Created By"
                    value={
                      createdBy ? (
                        <span>{createdBy.full_name || createdBy.email}</span>
                      ) : (
                        <span className="text-gray-400">Unknown</span>
                      )
                    }
                  />
                  <DetailField
                    label="Visibility"
                    value={
                      <span className={`inline-flex items-center gap-1.5 ${company.is_public ? 'text-green-600' : 'text-gray-500'}`}>
                        {company.is_public ? <EyeIcon className="w-4 h-4" /> : <EyeSlashIcon className="w-4 h-4" />}
                        {company.is_public ? 'Public' : 'Private'}
                      </span>
                    }
                  />
                </dl>
              </CardContent>
            </Card>
          )}

          {/* Drives Tab */}
          {activeTab === 'drives' && (
            <Card>
              <CardHeader>
                <CardTitle className="flex items-center gap-2">
                  <Squares2X2Icon className="w-5 h-5 text-ocean-500" />
                  Placement Drives
                </CardTitle>
                <CardDescription>{drives.length} drive(s) associated with {company.name}.</CardDescription>
              </CardHeader>
              <CardContent>
                {drives.length === 0 ? (
                  <EmptyState
                    title="No drives yet"
                    description={`Create a placement drive to start recruiting with ${company.name}.`}
                    icon={<Squares2X2Icon className="h-12 w-12" />}
                  />
                ) : (
                  <div className="space-y-2">
                    {drives.map((drive) => (
                      <div key={drive.id} className="flex items-center justify-between p-3 rounded-lg border border-gray-200 hover:border-ocean-300 transition-colors">
                        <div className="min-w-0">
                          <Link to={`/placement-staff/drives/${drive.id}`} className="text-sm font-medium text-gray-900 hover:text-ocean-600">
                            {drive.title}
                          </Link>
                          <p className="text-xs text-gray-500">
                            {drive.academic_year} · {drive.season} · {drive.drive_type || '—'}
                          </p>
                        </div>
                        <div className="flex items-center gap-2 flex-shrink-0">
                          <StatusBadge status={drive.status} />
                        </div>
                      </div>
                    ))}
                  </div>
                )}
              </CardContent>
            </Card>
          )}

          {/* Jobs Tab */}
          {activeTab === 'jobs' && (
            <Card>
              <CardHeader>
                <CardTitle className="flex items-center gap-2">
                  <BriefcaseIcon className="w-5 h-5 text-ocean-500" />
                  Jobs
                </CardTitle>
                <CardDescription>{jobs.length} job(s) posted by {company.name}.</CardDescription>
              </CardHeader>
              <CardContent>
                {jobs.length === 0 ? (
                  <EmptyState
                    title="No jobs yet"
                    description={`Jobs posted for ${company.name} will appear here.`}
                    icon={<BriefcaseIcon className="h-12 w-12" />}
                  />
                ) : (
                  <div className="space-y-2">
                    {jobs.map((job) => (
                      <div key={job.id} className="flex items-center justify-between p-3 rounded-lg border border-gray-200 hover:border-ocean-300 transition-colors">
                        <div className="min-w-0">
                          <p className="text-sm font-medium text-gray-900">{job.title}</p>
                          <p className="text-xs text-gray-500">
                            {job.job_type || '—'} · {job.location || '—'} · {formatDate(job.created_at)}
                          </p>
                        </div>
                        <div className="flex items-center gap-2 flex-shrink-0">
                          {job.placement_status && job.placement_status !== 'not_participating' && (
                            <StatusBadge status={job.placement_status} />
                          )}
                          <StatusBadge status={job.status} />
                        </div>
                      </div>
                    ))}
                  </div>
                )}
              </CardContent>
            </Card>
          )}

          {/* Team Tab */}
          {activeTab === 'team' && (
            <Card>
              <CardHeader>
                <CardTitle className="flex items-center gap-2">
                  <UsersIcon className="w-5 h-5 text-ocean-500" />
                  Team Members
                </CardTitle>
                <CardDescription>{team.length} member(s) associated with {company.name}.</CardDescription>
              </CardHeader>
              <CardContent>
                {team.length === 0 ? (
                  <EmptyState
                    title="No team members"
                    description="Team members associated with this company will appear here."
                    icon={<UsersIcon className="h-12 w-12" />}
                  />
                ) : (
                  <div className="space-y-2">
                    {team.map((member) => (
                      <div key={member.id} className="flex items-center justify-between p-3 rounded-lg border border-gray-200">
                        <div className="flex items-center gap-3 min-w-0">
                          <div className="h-8 w-8 rounded-full bg-gray-100 flex items-center justify-center flex-shrink-0">
                            <UserIcon className="h-4 w-4 text-gray-400" />
                          </div>
                          <div className="min-w-0">
                            <p className="text-sm font-medium text-gray-900 truncate">
                              {member.user_id ? member.user_id.slice(0, 8) + '...' : 'Unknown'}
                            </p>
                            <p className="text-xs text-gray-500">
                              {member.role || 'Member'} · Joined {formatDate(member.joined_at)}
                            </p>
                          </div>
                        </div>
                        <StatusBadge status={member.is_active ? 'active' : 'inactive'} />
                      </div>
                    ))}
                  </div>
                )}
              </CardContent>
            </Card>
          )}

          {/* Notes Tab — Inline Editable */}
          {activeTab === 'notes' && (
            <Card>
              <CardHeader>
                <CardTitle className="flex items-center gap-2">
                  <ClipboardDocumentListIcon className="w-5 h-5 text-ocean-500" />
                  Notes
                </CardTitle>
                <CardDescription>Track conversations, next steps, and context for {company.name}.</CardDescription>
              </CardHeader>
              <CardContent>
                {editingNotes ? (
                  <div className="space-y-3">
                    <textarea
                      value={notesDraft}
                      onChange={(e) => setNotesDraft(e.target.value)}
                      rows={6}
                      autoFocus
                      className="w-full rounded-lg border border-gray-300 p-3 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none resize-y"
                      placeholder="Add notes about this company..."
                    />
                    <div className="flex justify-end gap-2">
                      <Button
                        variant="outline"
                        size="sm"
                        onClick={() => { setEditingNotes(false); setNotesDraft(company.notes || ''); }}
                      >
                        Cancel
                      </Button>
                      <Button
                        size="sm"
                        onClick={handleSaveNotes}
                        disabled={savingNotes}
                      >
                        {savingNotes ? 'Saving...' : 'Save Notes'}
                      </Button>
                    </div>
                  </div>
                ) : (
                  <div className="space-y-3">
                    {company.notes ? (
                      <p className="text-sm text-gray-700 whitespace-pre-wrap leading-relaxed">
                        {company.notes}
                      </p>
                    ) : (
                      <EmptyState
                        title="No notes added"
                        description="Add notes to track conversations, next steps, and context for this company."
                      />
                    )}
                    <Button variant="outline" size="sm" onClick={() => setEditingNotes(true)}>
                      <PencilIcon className="w-4 h-4 mr-1" />
                      {company.notes ? 'Edit Notes' : 'Add Notes'}
                    </Button>
                  </div>
                )}
              </CardContent>
            </Card>
          )}

          {/* Activity Tab — Audit Trail */}
          {activeTab === 'activity' && (
            <Card data-testid="company-activity-tab">
              <CardHeader>
                <CardTitle className="flex items-center gap-2">
                  <ClockIcon className="w-5 h-5 text-ocean-500" />
                  Activity History
                </CardTitle>
                <CardDescription>Recent activity and audit trail for {company.name}.</CardDescription>
              </CardHeader>
              <CardContent>
                {activityLoading ? (
                  <div className="flex justify-center py-8">
                    <div className="animate-spin rounded-full h-6 w-6 border-b-2 border-ocean-500"></div>
                  </div>
                ) : activity.length === 0 ? (
                  <EmptyState
                    title="No activity recorded yet"
                    description="Actions related to this company will appear here as an audit trail."
                    icon={<ClockIcon className="h-12 w-12" />}
                  />
                ) : (
                  <ol data-testid="company-activity-list" className="relative border-l border-gray-200 ml-3 space-y-4">
                    {activity.map((entry, idx) => (
                      <li key={idx} className="ml-6">
                        <span className="absolute -left-[7px] flex h-3.5 w-3.5 items-center justify-center rounded-full bg-ocean-500 ring-2 ring-white" />
                        <div className="p-3 rounded-lg border border-gray-200 hover:border-ocean-300 transition-colors">
                          <div className="flex items-center justify-between gap-2">
                            <p className="text-sm font-medium text-gray-900">
                              {entry.action || 'Unknown action'}
                            </p>
                            <span className="text-xs text-gray-400 flex-shrink-0">
                              {formatDate(entry.created_at)} · {formatRelative(entry.created_at)}
                            </span>
                          </div>
                          <div className="mt-1 flex flex-wrap items-center gap-x-3 gap-y-1 text-xs text-gray-500">
                            {entry.route && (
                              <span className="inline-flex items-center gap-1">
                                <LinkIcon className="h-3 w-3" />
                                {entry.route}
                              </span>
                            )}
                            {entry.user_id && (
                              <span className="inline-flex items-center gap-1">
                                <UserIcon className="h-3 w-3" />
                                {entry.user_id.slice(0, 8)}...
                              </span>
                            )}
                          </div>
                        </div>
                      </li>
                    ))}
                  </ol>
                )}
              </CardContent>
            </Card>
          )}
          </div>
        </div>

        {/* Sidebar */}
        <div className="w-full lg:w-80 xl:w-96 space-y-6">
          {/* CRM Status Card */}
          <Card>
            <CardHeader>
              <CardTitle>CRM Status</CardTitle>
              <CardDescription>Current state in the pipeline.</CardDescription>
            </CardHeader>
            <CardContent className="space-y-4">
              <div className="flex items-center justify-between">
                <span className="text-sm text-gray-500">Verification</span>
                <StatusBadge status={company.verification_status || 'pending'} />
              </div>
              <div className="flex items-center justify-between">
                <span className="text-sm text-gray-500">Relationship</span>
                <StatusBadge status={company.relationship_status || 'prospect'} />
              </div>
              <div className="flex items-center justify-between">
                <span className="text-sm text-gray-500">Owner</span>
                <span className="text-sm text-gray-900">
                  {owner ? (owner.full_name || owner.email) : 'Unassigned'}
                </span>
              </div>
              <div className="flex items-center justify-between">
                <span className="text-sm text-gray-500">Visibility</span>
                <button
                  onClick={handleTogglePublic}
                  disabled={togglingPublic}
                  className={`inline-flex items-center gap-1.5 text-sm font-medium transition-colors disabled:opacity-50 ${
                    company.is_public ? 'text-green-600 hover:text-green-700' : 'text-gray-500 hover:text-gray-700'
                  }`}
                >
                  {company.is_public ? <EyeIcon className="w-4 h-4" /> : <EyeSlashIcon className="w-4 h-4" />}
                  {company.is_public ? 'Public' : 'Private'}
                  {togglingPublic && '...'}
                </button>
              </div>
              <div className="pt-3 border-t border-gray-100 space-y-2">
                <div className="flex items-center justify-between">
                  <span className="text-xs text-gray-500">Created</span>
                  <span className="text-xs text-gray-700">{formatDate(company.created_at)}</span>
                </div>
                <div className="flex items-center justify-between">
                  <span className="text-xs text-gray-500">Updated</span>
                  <span className="text-xs text-gray-700">{formatRelative(company.updated_at)}</span>
                </div>
              </div>
              <div className="pt-3 border-t border-gray-100">
                <Button asChild className="w-full">
                  <Link to={`/placement-staff/companies/${id}/edit`}>
                    <PencilIcon className="w-4 h-4 mr-1" />
                    Edit CRM
                  </Link>
                </Button>
              </div>
            </CardContent>
          </Card>

          {/* Quick Links Card */}
          <Card>
            <CardHeader>
              <CardTitle>Quick Links</CardTitle>
              <CardDescription>External profiles and actions.</CardDescription>
            </CardHeader>
            <CardContent className="space-y-2">
              <Button
                asChild
                variant="outline"
                className="w-full justify-start"
                disabled={!hasWebsite}
              >
                <SafeLink
                  href={company.website || '#'}
                  target="_blank"
                  rel="noopener noreferrer"
                  onClick={(e) => !hasWebsite && e.preventDefault()}
                >
                  <GlobeAltIcon className="w-4 h-4 mr-2" />
                  Visit website
                </SafeLink>
              </Button>
              <Button
                asChild
                variant="outline"
                className="w-full justify-start"
                disabled={!hasLinkedIn}
              >
                <SafeLink
                  href={company.linkedin_url || '#'}
                  target="_blank"
                  rel="noopener noreferrer"
                  onClick={(e) => !hasLinkedIn && e.preventDefault()}
                >
                  <LinkIcon className="w-4 h-4 mr-2" />
                  Open LinkedIn
                </SafeLink>
              </Button>
            </CardContent>
          </Card>
        </div>
      </div>
    </div>
  );
}
