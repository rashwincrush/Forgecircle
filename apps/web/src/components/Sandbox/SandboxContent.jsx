/**
 * SandboxContent — Main content area for the sandbox shell.
 *
 * REPLICATES the real V3 production components:
 *   - AdminDashboardV3 stat cards (v3-stat-card, v3-stat-icon teal/purple/amber, Heroicons)
 *   - PenpotDirectoryCard (premium alumni cards with avatar, chips, connection state)
 *   - JobCard (rounded cards with status pills, deadline, apply button)
 *   - Real V3 CSS classes (v3-card, fc-job-list, fc-job-row, fc-empty-state, etc.)
 *
 * Uses i18n for full-page translation.
 */

import React, { useState } from 'react';
import { useTranslation } from 'react-i18next';
import {
  UsersIcon,
  DocumentCheckIcon,
  BriefcaseIcon,
  ExclamationCircleIcon,
  ChartBarIcon,
  TrophyIcon,
  ClockIcon,
  MapPinIcon,
  CalendarIcon,
  UserGroupIcon,
  CheckBadgeIcon,
  ArrowRightIcon,
  CurrencyDollarIcon,
  HeartIcon,
  LightBulbIcon,
  LockClosedIcon,
  ArrowDownTrayIcon,
} from '@heroicons/react/24/outline';

// Import the REAL V3 CSS that the production app uses
import '../Dashboard/alumni-dashboard-v3.css';
import '../Layout/v3-unified-components.css';
import './sandbox-v3.css';

export default function SandboxContent({
  activeFeature,
  seedData,
  activeRole,
  activeLocale,
  discipline,
  sessionToken,
  onTrackActivity,
}) {
  const { t } = useTranslation();

  if (!seedData) {
    return (
      <div className="fc-empty-state">
        <ExclamationCircleIcon className="fc-empty-icon" />
        <div className="fc-empty-title">{t('sandbox.empty.loading')}</div>
      </div>
    );
  }

  switch (activeFeature) {
    case 'dashboard':
      return <DashboardView seedData={seedData} discipline={discipline} activeRole={activeRole} t={t} />;
    case 'directory':
      return <DirectoryView alumni={seedData.alumni_data || []} t={t} />;
    case 'events':
      return <EventsView events={seedData.events_data || []} t={t} />;
    case 'groups':
      return <GroupsView groups={seedData.groups_data || []} t={t} />;
    case 'contributions':
      return <ContributionsView contributions={seedData.contributions_data || []} t={t} />;
    case 'jobs':
      return <JobsView jobs={seedData.jobs_data || []} t={t} />;
    case 'jobs-campus':
      return <JobsView jobs={seedData.jobs_data || []} t={t} filter="campus" />;
    case 'jobs-employer':
      return <JobsView jobs={seedData.jobs_data || []} t={t} filter="employer" />;
    case 'jobs-alumni':
      return <JobsView jobs={seedData.jobs_data || []} t={t} filter="alumni" />;
    case 'jobs-saved':
      return <JobsView jobs={[]} t={t} filter="saved" />;
    case 'jobs-alerts':
      return <JobsView jobs={[]} t={t} filter="alerts" />;
    case 'jobs-manage':
      return <JobsView jobs={seedData.jobs_data || []} t={t} filter="manage" />;
    case 'mentorship':
      return <MentorshipView mentors={seedData.mentorship_data || []} t={t} />;
    case 'news':
      return <NewsView news={seedData.news_data || []} t={t} />;
    case 'export':
      return <ExportView seedData={seedData} onTrackActivity={onTrackActivity} t={t} />;
    case 'analytics':
      return <LockedFeatureView featureName={t('sandbox.empty.locked', { plan: 'Professional' })} icon={<ChartBarIcon className="fc-empty-icon" />} t={t} />;
    case 'campaigns':
      return <LockedFeatureView featureName={t('sandbox.empty.locked', { plan: 'Professional' })} icon={<BriefcaseIcon className="fc-empty-icon" />} t={t} />;
    case 'company':
      return <CompanyView companies={seedData.company_data || []} t={t} />;
    // Placement sub-views
    case 'placement-staff':
    case 'placement-companies':
    case 'placement-drives':
    case 'placement-outcomes':
    case 'placement-referrals':
    case 'placement-audit':
      return <PlacementView placements={seedData.placement_data || []} t={t} activeFeature={activeFeature} />;
    // Admin sub-views
    case 'admin':
    case 'admin-users':
    case 'admin-invites':
    case 'admin-activity':
    case 'admin-moderation':
    case 'admin-mentor-approvals':
    case 'admin-group-moderation':
    case 'admin-event-moderation':
    case 'admin-campaigns':
    case 'admin-giving-reports':
    case 'admin-analytics':
    case 'admin-notifications':
    case 'admin-insights':
    case 'admin-data-verify':
    case 'admin-data-tools':
    case 'admin-settings':
    case 'admin-email-templates':
    case 'admin-payments':
    case 'admin-content-reports':
    case 'admin-breach':
      return <AdminView adminItems={seedData.admin_data || []} t={t} activeFeature={activeFeature} />;
    default:
      return <DashboardView seedData={seedData} discipline={discipline} activeRole={activeRole} t={t} />;
  }
}

// ═══════════════════════════════════════════════════════════════
// DASHBOARD VIEW — Matches AdminDashboardV3 exactly
// ═══════════════════════════════════════════════════════════════
function DashboardView({ seedData, discipline, activeRole, t }) {
  const alumniCount = (seedData.alumni_data || []).length;
  const eventsCount = (seedData.events_data || []).length;
  const jobsCount = (seedData.jobs_data || []).length;
  const mentorCount = (seedData.mentorship_data || []).length;
  const adminItems = seedData.admin_data || [];
  const totalPending = adminItems.reduce((sum, item) => sum + (item.count || 0), 0);

  // Real AdminDashboardV3 stat cards — uses v3-stat-card, v3-stat-icon, Heroicons
  const stats = [
    {
      label: t('sandbox.dashboard.alumni'),
      value: alumniCount,
      icon: <UsersIcon className="w-6 h-6" />,
      iconClass: 'teal',
    },
    {
      label: t('sandbox.dashboard.events'),
      value: eventsCount,
      icon: <CalendarIcon className="w-6 h-6" />,
      iconClass: 'purple',
    },
    {
      label: t('sandbox.dashboard.jobs'),
      value: jobsCount,
      icon: <BriefcaseIcon className="w-6 h-6" />,
      iconClass: 'amber',
    },
    {
      label: t('sandbox.dashboard.mentors'),
      value: mentorCount,
      icon: <UserGroupIcon className="w-6 h-6" />,
      iconClass: 'teal',
    },
  ];

  const dashboardConfig = {
    institute_owner: { title: t('sandbox.dashboard.welcome'), subtitle: t('sandbox.dashboard.adminSubtitle'), showWorklist: true },
    admin: { title: t('sandbox.dashboard.welcome'), subtitle: t('sandbox.dashboard.adminSubtitle'), showWorklist: true },
    institute_admin: { title: t('sandbox.dashboard.welcome'), subtitle: t('sandbox.dashboard.adminSubtitle'), showWorklist: true },
    placement_officer: { title: t('sandbox.dashboard.welcome'), subtitle: t('sandbox.dashboard.placementSubtitle'), showWorklist: false },
    alumni: { title: t('sandbox.dashboard.welcome'), subtitle: t('sandbox.dashboard.alumniSubtitle'), showWorklist: false },
    student: { title: t('sandbox.dashboard.welcome'), subtitle: t('sandbox.dashboard.studentSubtitle'), showWorklist: false },
    employer: { title: t('sandbox.dashboard.welcome'), subtitle: t('sandbox.dashboard.employerSubtitle'), showWorklist: false },
  };
  const config = dashboardConfig[activeRole] || dashboardConfig.alumni;

  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{config.title}</h1>
        <p>{config.subtitle}</p>
      </header>

      {/* Real V3 stat cards grid */}
      <section className="v3-stats-grid">
        {stats.map((stat) => (
          <div key={stat.label} className="v3-stat-card" data-testid="stat-card">
            <div className={`v3-stat-icon ${stat.iconClass}`}>{stat.icon}</div>
            <div className="v3-stat-content">
              <div className="v3-stat-label">{stat.label}</div>
              <div className="v3-stat-value" data-testid="stat-value">
                {stat.value.toLocaleString()}
              </div>
            </div>
          </div>
        ))}
      </section>

      <div className="fc-dashboard-content">
        {/* Admin Worklist — matches AdminDashboardV3 exactly */}
        {config.showWorklist && (
          <section className="v3-card">
            <div className="v3-card-header">
              <h2>{t('sandbox.dashboard.adminWorklist')}</h2>
            </div>
            <div className="fc-job-list">
              {totalPending > 0 ? (
                adminItems.map((item, i) => (
                  <div key={i} className="fc-job-row">
                    <div className="fc-job-info">
                      <div className="fc-job-title">{item.type}</div>
                      <div className="fc-job-meta">
                        {t('sandbox.dashboard.pendingCount', { count: item.count, defaultValue: `${item.count} pending` })} · {item.oldestDate}
                      </div>
                    </div>
                    <span className={`fc-status-pill ${item.priority === 'High' || item.priority === 'عالي' || item.priority === 'उच्च' || item.priority === 'ഉയർന്ന' || item.priority === 'ઉચ્ચ' || item.priority === 'ਉੱਚ' || item.priority === 'ಉನ್ನತ' || item.priority === 'అధిక' ? 'fc-status-pending' : 'fc-status-success'}`}>
                      {item.priority}
                    </span>
                  </div>
                ))
              ) : (
                <div className="fc-job-row">
                  <div className="fc-job-info">
                    <div className="fc-job-title">{t('sandbox.dashboard.noPending')}</div>
                    <div className="fc-job-meta">{t('sandbox.dashboard.noPendingMeta')}</div>
                  </div>
                  <span className="fc-status-pill fc-status-success">{t('sandbox.common.clear')}</span>
                </div>
              )}
            </div>
          </section>
        )}

        {/* Recent Alumni — shows first 5 alumni in fc-job-row format */}
        <section className="v3-card">
          <div className="v3-card-header">
            <h2>{t('sandbox.common.recentAlumni')}</h2>
          </div>
          {alumniCount > 0 ? (
            <div className="fc-job-list">
              {(seedData.alumni_data || []).slice(0, 5).map((alumnus, i) => (
                <div key={i} className="fc-job-row">
                  <div className="fc-request-avatar">
                    {getInitials(alumnus.name)}
                  </div>
                  <div className="fc-job-info">
                    <div className="fc-job-title">{alumnus.name}</div>
                    <div className="fc-job-meta">
                      {alumnus.graduation_year} · {alumnus.degree}
                      {alumnus.company && ` · ${alumnus.position} at ${alumnus.company}`}
                    </div>
                  </div>
                </div>
              ))}
            </div>
          ) : (
            <EmptyState t={t} message={t('sandbox.directory.noData')} />
          )}
        </section>

        {/* Open Jobs — shows first 5 jobs */}
        <section className="v3-card">
          <div className="v3-card-header">
            <h2>{t('sandbox.common.openJobs')}</h2>
          </div>
          {jobsCount > 0 ? (
            <div className="fc-job-list">
              {(seedData.jobs_data || []).slice(0, 5).map((job, i) => (
                <div key={i} className="fc-job-row">
                  <div className="fc-job-info">
                    <div className="fc-job-title">{job.title}</div>
                    <div className="fc-job-meta">
                      {job.company} · {job.location} · {job.type}
                    </div>
                  </div>
                  <span className="fc-status-pill fc-status-success">{t('sandbox.common.live')}</span>
                </div>
              ))}
            </div>
          ) : (
            <EmptyState t={t} message={t('sandbox.jobs.noData')} />
          )}
        </section>
      </div>

      {/* Tour callout */}
      <div className="v3-card" style={{ marginTop: '20px', display: 'flex', gap: '16px', alignItems: 'flex-start' }}>
        <div style={{ flexShrink: 0 }}><LightBulbIcon className="w-6 h-6" style={{ color: 'var(--fc-accent-text)' }} /></div>
        <div>
          <div style={{ fontWeight: 700, color: 'var(--fc-text-heading)', marginBottom: '4px' }}>
            {t('sandbox.dashboard.tourActive')}
          </div>
          <div style={{ fontSize: '14px', color: 'var(--fc-text-body)', lineHeight: 1.5 }}>
            {t('sandbox.dashboard.tourActiveText')}
          </div>
        </div>
      </div>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// DIRECTORY VIEW — Matches PenpotDirectoryCard design
// ═══════════════════════════════════════════════════════════════
function DirectoryView({ alumni, t }) {
  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{t('sandbox.directory.title')}</h1>
        <p>{t('sandbox.directory.subtitle', { count: alumni.length })}</p>
      </header>

      {alumni.length === 0 ? (
        <div className="v3-card">
          <EmptyState t={t} message={t('sandbox.directory.noData')} />
        </div>
      ) : (
        <>
          {/* 3-column grid matching DirectoryGrid */}
          <div className="grid grid-cols-1 gap-4 md:grid-cols-2 xl:grid-cols-3" data-testid="directory-grid">
            {alumni.slice(0, 24).map((alumnus, i) => (
              <PenpotCard key={i} alumnus={alumnus} t={t} />
            ))}
          </div>

          {/* Data isolation callout */}
          <div className="v3-card" style={{ marginTop: '20px', display: 'flex', gap: '16px', alignItems: 'flex-start' }}>
            <div style={{ flexShrink: 0 }}><LockClosedIcon className="w-6 h-6" style={{ color: 'var(--fc-primary)' }} /></div>
            <div>
              <div style={{ fontWeight: 700, color: 'var(--fc-text-heading)', marginBottom: '4px' }}>
                {t('sandbox.directory.dataIsolated')}
              </div>
              <div style={{ fontSize: '14px', color: 'var(--fc-text-body)', lineHeight: 1.5 }}>
                {t('sandbox.directory.dataIsolatedText', { count: alumni.length })}
              </div>
            </div>
          </div>
        </>
      )}
    </div>
  );
}

// PenpotCard — replicates PenpotDirectoryCard visual structure
function PenpotCard({ alumnus, t }) {
  const displayName = toTitleCase(alumnus.name || 'Alumni');
  const initials = getInitials(displayName);
  const batch = alumnus.graduation_year;
  const batchLabel = batch ? `BATCH ${batch}` : null;
  const company = alumnus.company || null;
  const position = alumnus.position || null;
  const degree = alumnus.degree || null;
  const locationText = [alumnus?.city, alumnus?.country].filter(Boolean).join(', ') || null;

  // Chips — brand pill colors matching PenpotDirectoryCard
  const chips = [];
  if (degree) chips.push({ key: 'degree', label: degree, style: { background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)' } });
  if (position) chips.push({ key: 'role', label: position, style: { background: 'var(--fc-lavender-bg, var(--fc-primary-soft))', color: 'var(--fc-primary-text)' } });
  if (company) chips.push({ key: 'company', label: company, style: { background: 'var(--fc-gray-pill, var(--fc-surface-soft))', color: 'var(--fc-text-muted)' } });

  return (
    <article
      style={{
        background: 'var(--fc-surface)',
        border: '1px solid var(--fc-border)',
        borderRadius: 'var(--fc-radius-card)',
        boxShadow: 'var(--fc-shadow-card)',
      }}
      className="group overflow-hidden transition-all duration-200 hover:-translate-y-0.5"
      data-testid="directory-card"
    >
      {/* Thin colored top accent line */}
      <div style={{ height: '4px', backgroundColor: 'var(--fc-primary)' }} />

      <div className="p-6">
        {/* Header: avatar + name + batch */}
        <div className="flex items-start gap-3.5">
          <div
            style={{
              width: '52px',
              height: '52px',
              borderRadius: 'var(--fc-radius-avatar, 50%)',
              backgroundColor: 'var(--fc-primary)',
              color: 'var(--fc-text-on-primary)',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              fontSize: '18px',
              fontWeight: '700',
              lineHeight: '1',
              boxShadow: '0 4px 8px rgba(15, 23, 42, 0.12)',
              flexShrink: '0',
            }}
            aria-hidden="true"
          >
            {initials}
          </div>
          <div className="min-w-0 flex-1">
            <div className="flex flex-wrap items-center gap-2">
              <h3 className="truncate text-base font-bold tracking-tight" style={{ color: 'var(--fc-text-heading)' }} title={displayName}>
                {displayName}
              </h3>
            </div>
            {batchLabel && (
              <div className="text-xs font-bold tracking-wider mt-1" style={{ color: 'var(--fc-text-muted)', textTransform: 'uppercase' }}>
                {batchLabel}
              </div>
            )}
          </div>
        </div>

        {/* Chips grid */}
        {chips.length > 0 && (
          <div className="grid grid-cols-2 gap-2 mt-4">
            {chips.map((chip) => (
              <span
                key={chip.key}
                className="rounded-full px-3 py-1.5 text-xs font-medium text-center truncate"
                style={chip.style}
              >
                {chip.label}
              </span>
            ))}
          </div>
        )}

        {/* Location */}
        {locationText && (
          <div className="flex items-center gap-1.5 mt-3 text-sm" style={{ color: 'var(--fc-text-body)' }}>
            <MapPinIcon className="w-4 h-4 flex-shrink-0" style={{ color: 'var(--fc-text-muted)' }} />
            <span className="truncate">{locationText}</span>
          </div>
        )}

        {/* Connection state pill */}
        <div className="mt-4">
          <span
            className="inline-flex items-center px-3 py-1.5 rounded-full text-xs font-semibold"
            style={{ background: 'var(--fc-gray-pill, var(--fc-surface-soft))', color: 'var(--fc-text-muted)' }}
          >
            {t('sandbox.common.openToConnect')}
          </span>
        </div>

        {/* Actions */}
        <div className="flex gap-2 mt-4">
          <button
            type="button"
            style={{ background: 'var(--fc-primary)', color: 'var(--fc-text-on-primary)', borderRadius: 'var(--fc-radius-button)' }}
            className="flex-1 px-4 py-2.5 text-sm font-semibold transition-all active:scale-[0.98]"
          >
            {t('sandbox.common.connect')}
          </button>
          <button
            type="button"
            style={{ background: 'var(--fc-surface)', color: 'var(--fc-text-heading)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-button)' }}
            className="px-4 py-2.5 text-sm font-semibold transition-all hover:bg-slate-50 active:scale-[0.98]"
          >
            {t('sandbox.common.viewProfile')}
          </button>
        </div>
      </div>
    </article>
  );
}

// ═══════════════════════════════════════════════════════════════
// JOBS VIEW — Matches JobCard design
// ═══════════════════════════════════════════════════════════════
function JobsView({ jobs, t, filter }) {
  const filterLabels = {
    campus: t('sandbox.jobs.campusPlacements'),
    employer: t('sandbox.jobs.companyJobs'),
    alumni: t('sandbox.jobs.alumniReferrals'),
    saved: t('sandbox.jobs.savedJobs'),
    alerts: t('sandbox.jobs.jobAlerts'),
    manage: t('sandbox.jobs.myPostings'),
  };
  const title = filter ? (filterLabels[filter] || t('sandbox.jobs.title')) : t('sandbox.jobs.title');

  // Strict filtering: only show jobs whose source matches the filter.
  // No fallback to "all jobs" — if no jobs match, show empty state.
  let filteredJobs = jobs;
  if (filter && filter !== 'saved' && filter !== 'alerts' && filter !== 'manage') {
    filteredJobs = jobs.filter(j => j.source === filter);
  } else if (filter === 'manage') {
    // Employer manage view: show employer-sourced jobs
    filteredJobs = jobs.filter(j => j.source === 'employer');
  }

  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{title}</h1>
        <p>{t('sandbox.jobs.subtitle', { count: filteredJobs.length })}</p>
      </header>

      {filter === 'saved' || filter === 'alerts' ? (
        <div className="v3-card">
          <EmptyState t={t} message={filter === 'saved' ? t('sandbox.jobs.noSavedJobs') : t('sandbox.jobs.noAlerts')} />
        </div>
      ) : filteredJobs.length === 0 ? (
        <div className="v3-card">
          <EmptyState t={t} message={t('sandbox.jobs.noData')} />
        </div>
      ) : (
        <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
          {filteredJobs.map((job, i) => (
            <JobCardView key={i} job={job} t={t} />
          ))}
        </div>
      )}
    </div>
  );
}

// JobCardView — replicates JobCard visual structure
function JobCardView({ job, t }) {
  return (
    <article
      className="rounded-2xl border p-5 shadow-sm bg-white focus-within:ring-2 focus-within:ring-ocean-500 focus-within:ring-offset-2"
      style={{
        borderColor: 'var(--fc-border)',
        background: 'var(--fc-surface)',
      }}
    >
      <div className="flex items-start justify-between gap-3">
        <div className="space-y-1">
          <h3 className="text-lg font-semibold leading-snug" style={{ color: 'var(--fc-text-heading)' }}>
            {job.title}
          </h3>
          <p className="text-sm" style={{ color: 'var(--fc-text-body)' }}>{job.company || '—'}</p>
          <p className="text-xs" style={{ color: 'var(--fc-text-muted)' }}>{job.location || '—'}</p>
        </div>
        <div className="flex flex-col items-end gap-1.5">
          <span
            className="text-xs font-semibold px-2.5 py-1 rounded-full border"
            style={{
              background: 'var(--fc-success-soft)',
              color: 'var(--fc-success-text)',
              borderColor: 'var(--fc-success)',
            }}
          >
            {t('sandbox.common.live')}
          </span>
          {job.type && (
            <span className="text-xs font-medium px-2 py-0.5 rounded-full" style={{ background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)' }}>
              {job.type}
            </span>
          )}
        </div>
      </div>

      {job.description && (
        <div className="mt-3 text-sm leading-relaxed line-clamp-3" style={{ color: 'var(--fc-text-body)' }}>
          {job.description}
        </div>
      )}

      <div className="mt-4 flex items-center justify-between text-xs" style={{ color: 'var(--fc-text-muted)' }}>
        <span className="font-medium">
          {t('sandbox.jobs.applicants', { count: job.applicants || 0 })}
        </span>
        {job.salary && (
          <span className="font-medium">{job.salary}</span>
        )}
      </div>

      {job.referredBy && (
        <div className="mt-3 flex items-center gap-2 text-xs" style={{ color: 'var(--fc-primary-text)' }}>
          <UserGroupIcon className="w-4 h-4" />
          <span className="font-medium">{t('sandbox.jobs.referredBy', { name: job.referredBy })}</span>
        </div>
      )}

      <div className="mt-4 flex gap-2">
        <button
          type="button"
          className="inline-flex items-center justify-center rounded-lg text-sm font-semibold px-4 py-2 shadow-sm transition-all"
          style={{
            background: 'var(--fc-primary)',
            color: 'var(--fc-text-on-primary)',
            borderRadius: 'var(--fc-radius-button)',
          }}
        >
          {t('sandbox.common.applyNow')}
        </button>
        <button
          type="button"
          className="inline-flex items-center justify-center rounded-lg border text-sm font-semibold px-4 py-2 transition-all hover:bg-slate-50"
          style={{
            borderColor: 'var(--fc-border)',
            color: 'var(--fc-text-heading)',
            borderRadius: 'var(--fc-radius-button)',
          }}
        >
          {t('sandbox.common.viewDetails')}
        </button>
      </div>
    </article>
  );
}

// ═══════════════════════════════════════════════════════════════
// EVENTS VIEW — Uses fc-event-date date boxes
// ═══════════════════════════════════════════════════════════════
function EventsView({ events, t }) {
  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{t('sandbox.events.title')}</h1>
        <p>{t('sandbox.events.subtitle', { count: events.length })}</p>
      </header>

      {events.length === 0 ? (
        <div className="v3-card">
          <EmptyState t={t} message={t('sandbox.events.noData')} />
        </div>
      ) : (
        <div className="v3-card">
          <div className="fc-event-list">
            {events.map((event, i) => {
              const eventDate = event.date ? new Date(event.date) : null;
              const month = eventDate ? eventDate.toLocaleString('en', { month: 'short' }).toUpperCase() : '—';
              const day = eventDate ? eventDate.getDate() : '—';
              return (
                <div key={i} className="fc-event-row">
                  {/* Date box — matches fc-event-date */}
                  <div className="fc-event-date">
                    <div className="fc-event-month">{month}</div>
                    <div className="fc-event-day">{day}</div>
                  </div>
                  <div className="fc-event-info">
                    <div className="fc-event-title">{event.name}</div>
                    <div className="fc-event-meta">
                      {event.location} · {t('sandbox.common.attendees', { count: event.attendees })}
                    </div>
                  </div>
                  <span className="fc-status-pill fc-status-success">{event.type || 'Event'}</span>
                </div>
              );
            })}
          </div>
        </div>
      )}
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// MENTORSHIP VIEW
// ═══════════════════════════════════════════════════════════════
function MentorshipView({ mentors, t }) {
  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{t('sandbox.mentorship.title')}</h1>
        <p>{t('sandbox.mentorship.subtitle', { count: mentors.length })}</p>
      </header>

      {mentors.length === 0 ? (
        <div className="v3-card">
          <EmptyState t={t} message={t('sandbox.mentorship.noData')} />
        </div>
      ) : (
        <div className="v3-card">
          <div className="fc-job-list">
            {mentors.map((mentor, i) => (
              <div key={i} className="fc-job-row">
                <div className="fc-request-avatar">
                  {getInitials(mentor.mentor_name)}
                </div>
                <div className="fc-job-info">
                  <div className="fc-job-title">{mentor.mentor_name}</div>
                  <div className="fc-job-meta">
                    {mentor.expertise} · {t('sandbox.common.mentoring', { name: mentor.mentee_name })} · {t('sandbox.common.sessions', { count: mentor.sessions })}
                  </div>
                </div>
                <span className="fc-status-pill fc-status-success">{t('sandbox.common.active')}</span>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// NEWS VIEW
// ═══════════════════════════════════════════════════════════════
function NewsView({ news, t }) {
  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{t('sandbox.news.title')}</h1>
      </header>

      {news.length === 0 ? (
        <div className="v3-card">
          <EmptyState t={t} message={t('sandbox.news.noData')} />
        </div>
      ) : (
        <div className="fc-dashboard-content">
          {news.map((item, i) => (
            <article key={i} className="v3-card fc-full-width">
              <div className="fc-event-meta" style={{ marginBottom: '8px' }}>{item.date}</div>
              <h2 className="v3-card-title">{item.title}</h2>
              <p className="v3-card-content" style={{ marginTop: '8px' }}>{item.content}</p>
            </article>
          ))}
        </div>
      )}
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// GROUPS VIEW
// ═══════════════════════════════════════════════════════════════
function GroupsView({ groups, t }) {
  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{t('sandbox.groups.title')}</h1>
        <p>{t('sandbox.groups.subtitle')}</p>
      </header>
      {groups.length === 0 ? (
        <div className="v3-card">
          <EmptyState t={t} message={t('sandbox.groups.noData', { defaultValue: 'No groups available' })} />
        </div>
      ) : (
        <div className="v3-card">
          <div className="fc-job-list">
            {groups.map((g, i) => (
              <div key={i} className="fc-job-row">
                <div className="fc-request-avatar">
                  {(g.name || '?').charAt(0)}
                </div>
                <div className="fc-job-info">
                  <div className="fc-job-title">{g.name}</div>
                  <div className="fc-job-meta">
                    {t('sandbox.groups.members', { count: g.members, posts: g.posts })} · {g.category}
                  </div>
                </div>
                <span className="fc-status-pill fc-status-success">{t('sandbox.common.active')}</span>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// CONTRIBUTIONS VIEW
// ═══════════════════════════════════════════════════════════════
function ContributionsView({ contributions, t }) {
  const totalRaised = contributions.reduce((sum, c) => sum + (c.amount || 0), 0);
  const donorCount = contributions.length;
  const avgGift = donorCount > 0 ? Math.round(totalRaised / donorCount) : 0;
  const formattedTotal = totalRaised >= 100000
    ? `₹${(totalRaised / 100000).toFixed(1)}L`
    : `₹${totalRaised.toLocaleString()}`;

  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{t('sandbox.contributions.title')}</h1>
        <p>{t('sandbox.contributions.subtitle')}</p>
      </header>
      <section className="v3-stats-grid">
        <div className="v3-stat-card">
          <div className="v3-stat-icon teal"><CurrencyDollarIcon className="w-6 h-6" /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">{t('sandbox.contributions.totalRaised')}</div>
            <div className="v3-stat-value">{formattedTotal}</div>
          </div>
        </div>
        <div className="v3-stat-card">
          <div className="v3-stat-icon purple"><UserGroupIcon className="w-6 h-6" /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">{t('sandbox.contributions.donors')}</div>
            <div className="v3-stat-value">{donorCount}</div>
          </div>
        </div>
        <div className="v3-stat-card">
          <div className="v3-stat-icon amber"><HeartIcon className="w-6 h-6" /></div>
          <div className="v3-stat-content">
            <div className="v3-stat-label">{t('sandbox.contributions.avgGift')}</div>
            <div className="v3-stat-value">₹{avgGift.toLocaleString()}</div>
          </div>
        </div>
      </section>
      {contributions.length > 0 && (
        <div className="v3-card" style={{ marginTop: '20px' }}>
          <div className="v3-card-header">
            <h2>{t('sandbox.contributions.recentDonations', { defaultValue: 'Recent Donations' })}</h2>
          </div>
          <div className="fc-job-list">
            {contributions.map((c, i) => (
              <div key={i} className="fc-job-row">
                <div className="fc-request-avatar">
                  {getInitials(c.donor)}
                </div>
                <div className="fc-job-info">
                  <div className="fc-job-title">{c.donor}</div>
                  <div className="fc-job-meta">{c.purpose} · {c.date} · {t('sandbox.contributions.classOf', { year: c.year, defaultValue: `Class of ${c.year}` })}</div>
                </div>
                <span className="fc-status-pill fc-status-success">₹{(c.amount).toLocaleString()}</span>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// COMPANY VIEW (Employer)
// ═══════════════════════════════════════════════════════════════
function CompanyView({ companies, t }) {
  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{t('sandbox.company.title')}</h1>
        <p>{t('sandbox.company.subtitle')}</p>
      </header>
      {companies.length === 0 ? (
        <div className="v3-card">
          <EmptyState t={t} message={t('sandbox.company.noData', { defaultValue: 'No company data available' })} />
        </div>
      ) : (
        <div className="v3-card">
          <div className="v3-card-header">
            <h2>{t('sandbox.company.details', { defaultValue: 'Company Directory' })}</h2>
          </div>
          <div className="fc-job-list">
            {companies.map((c, i) => (
              <div key={i} className="fc-job-row">
                <div className="fc-request-avatar">
                  {getInitials(c.name)}
                </div>
                <div className="fc-job-info">
                  <div className="fc-job-title">{c.name}</div>
                  <div className="fc-job-meta">
                    {c.industry} · {c.location} · {c.employees} · {t('sandbox.company.openPositions', { count: c.openPositions, defaultValue: `${c.openPositions} open positions` })}
                  </div>
                </div>
                <span className={`fc-status-pill ${c.verified ? 'fc-status-success' : 'fc-status-pending'}`}>
                  {c.verified ? t('sandbox.common.verified') : t('sandbox.common.pending', { defaultValue: 'Pending' })}
                </span>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// PLACEMENT VIEW (Placement Officer)
// ═══════════════════════════════════════════════════════════════
function PlacementView({ placements, t, activeFeature }) {
  const featureTitles = {
    'placement-staff': t('sandbox.placement.title'),
    'placement-companies': t('sandbox.placement.companies'),
    'placement-drives': t('sandbox.placement.title'),
    'placement-outcomes': t('sandbox.placement.outcomes'),
    'placement-referrals': t('sandbox.placement.referrals'),
    'placement-audit': t('sandbox.placement.auditTrail'),
  };
  const title = featureTitles[activeFeature] || t('sandbox.placement.title');
  const totalPlaced = placements.reduce((sum, p) => sum + (p.studentsPlaced || 0), 0);
  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{title}</h1>
        <p>{t('sandbox.placement.subtitle')}</p>
      </header>
      {placements.length > 0 && (
        <section className="v3-stats-grid">
          <div className="v3-stat-card">
            <div className="v3-stat-icon teal"><BriefcaseIcon className="w-6 h-6" /></div>
            <div className="v3-stat-content">
              <div className="v3-stat-label">{t('sandbox.placement.totalDrives', { defaultValue: 'Placement Drives' })}</div>
              <div className="v3-stat-value">{placements.length}</div>
            </div>
          </div>
          <div className="v3-stat-card">
            <div className="v3-stat-icon purple"><UsersIcon className="w-6 h-6" /></div>
            <div className="v3-stat-content">
              <div className="v3-stat-label">{t('sandbox.placement.totalPlaced', { defaultValue: 'Students Placed' })}</div>
              <div className="v3-stat-value">{totalPlaced}</div>
            </div>
          </div>
        </section>
      )}
      <div className="v3-card" style={{ marginTop: '20px' }}>
        {placements.length === 0 ? (
          <EmptyState t={t} message={t('sandbox.placement.noData', { defaultValue: 'No placement drives available' })} />
        ) : (
          <div className="fc-job-list">
            {placements.map((p, i) => (
              <div key={i} className="fc-job-row">
                <div className="fc-job-info">
                  <div className="fc-job-title">{p.company} — {p.role}</div>
                  <div className="fc-job-meta">
                    {p.package} · {p.date} · {t('sandbox.placement.studentsPlaced', { count: p.studentsPlaced, defaultValue: `${p.studentsPlaced} students placed` })}
                  </div>
                </div>
                <span className={`fc-status-pill ${p.status === 'Open' || p.status === 'مفتوح' || p.status === 'খোলা' || p.status === 'खुला' || p.status === 'திறந்த' || p.status === 'തുറന്നു' ? 'fc-status-success' : p.status === 'Upcoming' || p.status === 'قادم' || p.status === 'আসন্ন' || p.status === 'आगामी' || p.status === 'வரவிருக்கிறது' || p.status === 'വരാനിരിക്കുന്നു' ? 'fc-status-pending' : 'fc-status-info'}`}>
                  {p.status}
                </span>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// ADMIN VIEW
// ═══════════════════════════════════════════════════════════════
function AdminView({ adminItems, t, activeFeature }) {
  const featureTitles = {
    'admin': t('sandbox.admin.title'),
    'admin-users': t('sandbox.admin.userManagement'),
    'admin-invites': t('sandbox.admin.inviteUsers'),
    'admin-activity': t('sandbox.admin.activityLogs'),
    'admin-moderation': t('sandbox.admin.contentModeration'),
    'admin-mentor-approvals': t('sandbox.admin.mentorApprovals'),
    'admin-group-moderation': t('sandbox.admin.groupModeration'),
    'admin-event-moderation': t('sandbox.admin.eventModeration'),
    'admin-campaigns': t('sandbox.admin.campaigns'),
    'admin-giving-reports': t('sandbox.admin.givingReports'),
    'admin-analytics': t('sandbox.admin.analytics'),
    'admin-notifications': t('sandbox.admin.notificationAnalytics'),
    'admin-insights': t('sandbox.admin.insights'),
    'admin-data-verify': t('sandbox.admin.dataVerification'),
    'admin-data-tools': t('sandbox.admin.dataTools'),
    'admin-settings': t('sandbox.admin.institutionSettings'),
    'admin-email-templates': t('sandbox.admin.emailTemplates'),
    'admin-payments': t('sandbox.admin.payments'),
    'admin-content-reports': t('sandbox.admin.contentReports'),
    'admin-breach': t('sandbox.admin.breachReport'),
  };
  const title = featureTitles[activeFeature] || t('sandbox.admin.title');
  const totalPending = adminItems.reduce((sum, item) => sum + (item.count || 0), 0);
  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{title}</h1>
        <p>{t('sandbox.admin.subtitle')}</p>
      </header>
      <div className="fc-dashboard-content">
        {adminItems.length > 0 && (
          <section className="v3-card">
            <div className="v3-card-header">
              <h2>{t('sandbox.admin.pendingApprovals', { defaultValue: 'Pending Approvals' })} ({totalPending})</h2>
            </div>
            <div className="fc-job-list">
              {adminItems.map((item, i) => (
                <div key={i} className="fc-job-row fc-clickable-row">
                  <div className="fc-job-info">
                    <div className="fc-job-title">{item.type}</div>
                    <div className="fc-job-meta">
                      {t('sandbox.admin.pendingCount', { count: item.count, defaultValue: `${item.count} pending` })} · {t('sandbox.admin.oldestDate', { date: item.oldestDate, defaultValue: `Oldest: ${item.oldestDate}` })}
                    </div>
                  </div>
                  <span className={`fc-status-pill ${item.priority === 'High' || item.priority === 'عالي' || item.priority === 'उच्च' || item.priority === 'ഉയർന്ന' || item.priority === 'উচ্চ' ? 'fc-status-pending' : 'fc-status-info'}`}>
                    {item.priority}
                  </span>
                </div>
              ))}
            </div>
          </section>
        )}
        <section className="v3-card">
          <div className="v3-card-header">
            <h2>{title}</h2>
          </div>
          <div className="fc-job-list">
            <div className="fc-job-row fc-clickable-row">
              <div className="fc-job-info">
                <div className="fc-job-title">{t('sandbox.admin.manageUsers')}</div>
                <div className="fc-job-meta">{t('sandbox.admin.manageUsersMeta')}</div>
              </div>
              <ArrowRightIcon className="w-5 h-5" style={{ color: 'var(--fc-text-muted)' }} />
            </div>
            <div className="fc-job-row fc-clickable-row">
              <div className="fc-job-info">
                <div className="fc-job-title">{t('sandbox.admin.contentModeration')}</div>
                <div className="fc-job-meta">{t('sandbox.admin.contentModerationMeta')}</div>
              </div>
              <ArrowRightIcon className="w-5 h-5" style={{ color: 'var(--fc-text-muted)' }} />
            </div>
            <div className="fc-job-row fc-clickable-row">
              <div className="fc-job-info">
                <div className="fc-job-title">{t('sandbox.admin.institutionSettings')}</div>
                <div className="fc-job-meta">{t('sandbox.admin.institutionSettingsMeta')}</div>
              </div>
              <ArrowRightIcon className="w-5 h-5" style={{ color: 'var(--fc-text-muted)' }} />
            </div>
          </div>
        </section>
      </div>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// LOCKED FEATURE VIEW (Crown Jewels)
// ═══════════════════════════════════════════════════════════════
function LockedFeatureView({ featureName, icon, t }) {
  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{t('sandbox.common.crownJewelFeature')}</h1>
      </header>
      <div className="v3-card">
        <div className="fc-empty-state">
          {icon}
          <div className="fc-empty-title">{t('sandbox.common.premiumFeature')}</div>
          <div className="fc-empty-text">{featureName}</div>
        </div>
      </div>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// EXPORT VIEW
// ═══════════════════════════════════════════════════════════════
function ExportView({ seedData, onTrackActivity, t }) {
  const [exported, setExported] = useState(false);

  const exportToCSV = (data, filename, headers) => {
    if (!data || data.length === 0) return;
    const csvHeaders = headers.join(',');
    const csvRows = data.map((row) =>
      headers.map((h) => {
        const val = row[h] || '';
        const escaped = String(val).replace(/"/g, '""');
        return escaped.includes(',') || escaped.includes('"') || escaped.includes('\n')
          ? `"${escaped}"`
          : escaped;
      }).join(',')
    );
    const csv = [csvHeaders, ...csvRows].join('\n');
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url;
    link.download = filename;
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    URL.revokeObjectURL(url);
    setExported(true);
    if (onTrackActivity) onTrackActivity('features_explored', 'csv_export');
  };

  return (
    <div>
      <header className="v3-dashboard-page-header">
        <h1>{t('sandbox.export.title')}</h1>
        <p>{t('sandbox.export.subtitle')}</p>
      </header>

      {/* No lock-in callout */}
      <div className="v3-card" style={{ display: 'flex', gap: '16px', alignItems: 'flex-start', marginBottom: '20px' }}>
        <CheckBadgeIcon className="w-6 h-6 flex-shrink-0" style={{ color: 'var(--fc-success)' }} />
        <div>
          <div style={{ fontWeight: 700, color: 'var(--fc-text-heading)', marginBottom: '4px' }}>
            {t('sandbox.export.noLockin')}
          </div>
          <div style={{ fontSize: '14px', color: 'var(--fc-text-body)', lineHeight: 1.5 }}>
            {t('sandbox.export.noLockinText')}
          </div>
        </div>
      </div>

      {/* Export buttons as fc-job-row */}
      <div className="v3-card">
        <div className="fc-job-list">
          <button
            onClick={() => exportToCSV(
              seedData.alumni_data,
              'forgecircle_alumni_export.csv',
              ['name', 'email', 'graduation_year', 'degree', 'company', 'position', 'city', 'country']
            )}
            className="fc-job-row fc-clickable-row"
            style={{ cursor: 'pointer', width: '100%', textAlign: 'left', background: 'transparent', border: 'none' }}
          >
            <div className="fc-job-info">
              <div className="fc-job-title" style={{ display: 'flex', alignItems: 'center', gap: '6px' }}><ArrowDownTrayIcon className="w-4 h-4" /> {t('sandbox.export.exportAlumni')}</div>
              <div className="fc-job-meta">{t('sandbox.export.records', { count: (seedData.alumni_data || []).length })}</div>
            </div>
            <span className="fc-status-pill fc-status-pending">{t('sandbox.export.download')}</span>
          </button>

          <button
            onClick={() => exportToCSV(
              seedData.events_data,
              'forgecircle_events_export.csv',
              ['name', 'date', 'location', 'attendees', 'type']
            )}
            className="fc-job-row fc-clickable-row"
            style={{ cursor: 'pointer', width: '100%', textAlign: 'left', background: 'transparent', border: 'none' }}
          >
            <div className="fc-job-info">
              <div className="fc-job-title" style={{ display: 'flex', alignItems: 'center', gap: '6px' }}><ArrowDownTrayIcon className="w-4 h-4" /> {t('sandbox.export.exportEvents')}</div>
              <div className="fc-job-meta">{t('sandbox.export.records', { count: (seedData.events_data || []).length })}</div>
            </div>
            <span className="fc-status-pill fc-status-pending">{t('sandbox.export.download')}</span>
          </button>

          <button
            onClick={() => exportToCSV(
              seedData.jobs_data,
              'forgecircle_jobs_export.csv',
              ['title', 'company', 'location', 'type', 'salary', 'applicants']
            )}
            className="fc-job-row fc-clickable-row"
            style={{ cursor: 'pointer', width: '100%', textAlign: 'left', background: 'transparent', border: 'none' }}
          >
            <div className="fc-job-info">
              <div className="fc-job-title" style={{ display: 'flex', alignItems: 'center', gap: '6px' }}><ArrowDownTrayIcon className="w-4 h-4" /> {t('sandbox.export.exportJobs')}</div>
              <div className="fc-job-meta">{t('sandbox.export.records', { count: (seedData.jobs_data || []).length })}</div>
            </div>
            <span className="fc-status-pill fc-status-pending">{t('sandbox.export.download')}</span>
          </button>
        </div>
      </div>

      {exported && (
        <div className="v3-card" style={{ marginTop: '20px', display: 'flex', gap: '16px', alignItems: 'flex-start' }}>
          <CheckBadgeIcon className="w-6 h-6 flex-shrink-0" style={{ color: 'var(--fc-success)' }} />
          <div>
            <div style={{ fontWeight: 700, color: 'var(--fc-text-heading)', marginBottom: '4px' }}>
              {t('sandbox.export.downloaded')}
            </div>
            <div style={{ fontSize: '14px', color: 'var(--fc-text-body)', lineHeight: 1.5 }}>
              {t('sandbox.export.downloadedText')}
            </div>
          </div>
        </div>
      )}

      {/* API Access Preview */}
      <div className="v3-card" style={{ marginTop: '20px' }}>
        <div className="v3-card-header">
          <h2>{t('sandbox.export.apiAccess')}</h2>
        </div>
        <pre style={{
          fontSize: '12px',
          color: 'var(--fc-text-body)',
          overflowX: 'auto',
          background: 'var(--fc-surface-soft)',
          borderRadius: 'var(--fc-radius-input)',
          border: '1px solid var(--fc-border)',
          padding: '12px',
          margin: 0,
          fontFamily: 'monospace',
        }}>
{`# Get all alumni from your institution
curl -X GET \\
  https://api.forgecircle.com/v1/alumni \\
  -H "Authorization: Bearer YOUR_API_KEY"

# Response: JSON array of all alumni profiles
# Included in every plan — no extra cost`}
        </pre>
      </div>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// SHARED HELPERS
// ═══════════════════════════════════════════════════════════════
function EmptyState({ message, t }) {
  return (
    <div className="fc-empty-state">
      <ExclamationCircleIcon className="fc-empty-icon" />
      <div className="fc-empty-title">{t ? t('sandbox.common.noDataYet') : 'No data yet'}</div>
      <div className="fc-empty-text">{message}</div>
    </div>
  );
}

function toTitleCase(str) {
  if (!str) return str;
  return str.toLowerCase().split(' ').map((w) => w.charAt(0).toUpperCase() + w.slice(1)).join(' ');
}

function getInitials(name) {
  if (!name) return '?';
  const parts = name.split(' ').filter(Boolean);
  if (parts.length === 0) return '?';
  if (parts.length === 1) return parts[0][0].toUpperCase();
  return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
}
