/**
 * SandboxContent — Main content area for the sandbox shell.
 *
 * REPLICATES the real V3 dashboard design + uses i18n for full-page
 * translation (not just the sidebar).
 */

import React, { useState } from 'react';
import { useTranslation } from 'react-i18next';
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
      <div className="sandbox-empty">
        <div className="sandbox-empty-icon">⏳</div>
        <div className="sandbox-empty-title">{t('sandbox.empty.loading')}</div>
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
      return <GroupsView t={t} />;
    case 'contributions':
      return <ContributionsView t={t} />;
    case 'jobs':
      return <JobsView jobs={seedData.jobs_data || []} t={t} />;
    case 'mentorship':
      return <MentorshipView mentors={seedData.mentorship_data || []} t={t} />;
    case 'news':
      return <NewsView news={seedData.news_data || []} t={t} />;
    case 'export':
      return <ExportView seedData={seedData} onTrackActivity={onTrackActivity} t={t} />;
    case 'analytics':
      return <LockedFeatureView featureName={t('sandbox.empty.locked', { plan: 'Professional' })} icon="📈" t={t} />;
    case 'campaigns':
      return <LockedFeatureView featureName={t('sandbox.empty.locked', { plan: 'Professional' })} icon="📧" t={t} />;
    case 'company':
      return <CompanyView t={t} />;
    case 'placement-staff':
      return <PlacementView t={t} />;
    case 'admin':
      return <AdminView t={t} />;
    default:
      return <DashboardView seedData={seedData} discipline={discipline} activeRole={activeRole} t={t} />;
  }
}

function DashboardView({ seedData, discipline, activeRole, t }) {
  const stats = [
    { label: t('sandbox.dashboard.alumni'), value: (seedData.alumni_data || []).length, icon: '🎓' },
    { label: t('sandbox.dashboard.events'), value: (seedData.events_data || []).length, icon: '📅' },
    { label: t('sandbox.dashboard.jobs'), value: (seedData.jobs_data || []).length, icon: '💼' },
    { label: t('sandbox.dashboard.mentors'), value: (seedData.mentorship_data || []).length, icon: '🤝' },
  ];

  const dashboardConfig = {
    institute_owner: { title: t('sandbox.dashboard.welcome'), subtitle: t('sandbox.dashboard.adminSubtitle'), showWorklist: true },
    admin: { title: t('sandbox.dashboard.welcome'), subtitle: t('sandbox.dashboard.adminSubtitle'), showWorklist: true },
    tenant_admin: { title: t('sandbox.dashboard.welcome'), subtitle: t('sandbox.dashboard.adminSubtitle'), showWorklist: true },
    placement_officer: { title: t('sandbox.dashboard.welcome'), subtitle: t('sandbox.dashboard.placementSubtitle'), showWorklist: false },
    alumni: { title: t('sandbox.dashboard.welcome'), subtitle: t('sandbox.dashboard.alumniSubtitle'), showWorklist: false },
    student: { title: t('sandbox.dashboard.welcome'), subtitle: t('sandbox.dashboard.studentSubtitle'), showWorklist: false },
    employer: { title: t('sandbox.dashboard.welcome'), subtitle: t('sandbox.dashboard.employerSubtitle'), showWorklist: false },
  };
  const config = dashboardConfig[activeRole] || dashboardConfig.alumni;

  return (
    <div>
      <div className="sandbox-page-header">
        <h1>{config.title}</h1>
        <p>{config.subtitle}</p>
      </div>

      <div className="sandbox-stats-grid">
        {stats.map((stat) => (
          <div key={stat.label} className="sandbox-stat-card">
            <div className="sandbox-stat-icon">{stat.icon}</div>
            <div>
              <div className="sandbox-stat-label">{stat.label}</div>
              <div className="sandbox-stat-value">{stat.value}</div>
            </div>
          </div>
        ))}
      </div>

      {config.showWorklist && (
        <div className="sandbox-card">
          <div className="sandbox-card-header">
            <h2>{t('sandbox.dashboard.adminWorklist')}</h2>
          </div>
          <div className="sandbox-list">
            <div className="sandbox-list-row">
              <div className="sandbox-list-info">
                <div className="sandbox-list-title">{t('sandbox.dashboard.noPending')}</div>
                <div className="sandbox-list-meta">{t('sandbox.dashboard.noPendingMeta')}</div>
              </div>
            </div>
          </div>
        </div>
      )}

      <div className="sandbox-callout">
        <div className="sandbox-callout-icon">💡</div>
        <div>
          <div className="sandbox-callout-title">{t('sandbox.dashboard.tourActive')}</div>
          <div className="sandbox-callout-text">{t('sandbox.dashboard.tourActiveText')}</div>
        </div>
      </div>
    </div>
  );
}

function DirectoryView({ alumni, t }) {
  return (
    <div>
      <div className="sandbox-page-header">
        <h1>{t('sandbox.directory.title')}</h1>
        <p>{t('sandbox.directory.subtitle', { count: alumni.length })}</p>
      </div>

      {alumni.length === 0 ? (
        <EmptyState message={t('sandbox.directory.noData')} />
      ) : (
        <div className="sandbox-list">
          {alumni.slice(0, 50).map((alumnus, i) => (
            <div key={i} className="sandbox-list-row">
              <div className="sandbox-list-info">
                <div className="sandbox-list-title">{alumnus.name}</div>
                <div className="sandbox-list-meta">
                  {alumnus.graduation_year} · {alumnus.degree}
                  {alumnus.company && ` · ${alumnus.position} at ${alumnus.company}`}
                  {alumnus.city && ` · ${alumnus.city}, ${alumnus.country}`}
                </div>
              </div>
            </div>
          ))}
        </div>
      )}

      <div className="sandbox-callout">
        <div className="sandbox-callout-icon">🔒</div>
        <div>
          <div className="sandbox-callout-title">{t('sandbox.directory.dataIsolated')}</div>
          <div className="sandbox-callout-text">{t('sandbox.directory.dataIsolatedText', { count: alumni.length })}</div>
        </div>
      </div>
    </div>
  );
}

function EventsView({ events, t }) {
  return (
    <div>
      <div className="sandbox-page-header">
        <h1>{t('sandbox.events.title')}</h1>
        <p>{t('sandbox.events.subtitle', { count: events.length })}</p>
      </div>

      {events.length === 0 ? (
        <EmptyState message={t('sandbox.events.noData')} />
      ) : (
        <div className="sandbox-list">
          {events.map((event, i) => (
            <div key={i} className="sandbox-list-row">
              <div className="sandbox-list-info">
                <div className="sandbox-list-title">{event.name}</div>
                <div className="sandbox-list-meta">
                  {event.date} · {event.location} · {event.attendees} attendees
                </div>
              </div>
              <span className="sandbox-pill">{event.type}</span>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

function JobsView({ jobs, t }) {
  return (
    <div>
      <div className="sandbox-page-header">
        <h1>{t('sandbox.jobs.title')}</h1>
        <p>{t('sandbox.jobs.subtitle', { count: jobs.length })}</p>
      </div>

      {jobs.length === 0 ? (
        <EmptyState message={t('sandbox.jobs.noData')} />
      ) : (
        <div className="sandbox-list">
          {jobs.map((job, i) => (
            <div key={i} className="sandbox-list-row">
              <div className="sandbox-list-info">
                <div className="sandbox-list-title">{job.title}</div>
                <div className="sandbox-list-meta">
                  {job.company} · {job.location} · {job.type} · {job.salary || '—'}
                </div>
              </div>
              <span className="sandbox-pill">{t('sandbox.jobs.applicants', { count: job.applicants || 0 })}</span>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

function MentorshipView({ mentors, t }) {
  return (
    <div>
      <div className="sandbox-page-header">
        <h1>{t('sandbox.mentorship.title')}</h1>
        <p>{t('sandbox.mentorship.subtitle', { count: mentors.length })}</p>
      </div>

      {mentors.length === 0 ? (
        <EmptyState message={t('sandbox.mentorship.noData')} />
      ) : (
        <div className="sandbox-list">
          {mentors.map((mentor, i) => (
            <div key={i} className="sandbox-list-row">
              <div className="sandbox-list-info">
                <div className="sandbox-list-title">{mentor.mentor_name}</div>
                <div className="sandbox-list-meta">
                  {mentor.expertise} · Mentoring: {mentor.mentee_name} · {mentor.sessions} sessions
                </div>
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

function NewsView({ news, t }) {
  return (
    <div>
      <div className="sandbox-page-header">
        <h1>{t('sandbox.news.title')}</h1>
      </div>

      {news.length === 0 ? (
        <EmptyState message={t('sandbox.news.noData')} />
      ) : (
        <div className="sandbox-list">
          {news.map((item, i) => (
            <div key={i} className="sandbox-card">
              <div className="sandbox-list-meta" style={{ marginBottom: '4px' }}>{item.date}</div>
              <div className="sandbox-list-title">{item.title}</div>
              <div className="sandbox-list-meta" style={{ marginTop: '4px' }}>{item.content}</div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

function GroupsView({ t }) {
  const groups = [
    { name: 'Class of 2020', members: 156, posts: 12 },
    { name: 'Computer Science Alumni', members: 234, posts: 18 },
    { name: 'Mumbai Chapter', members: 89, posts: 7 },
    { name: 'Entrepreneurs Circle', members: 67, posts: 15 },
  ];
  return (
    <div>
      <div className="sandbox-page-header">
        <h1>{t('sandbox.groups.title')}</h1>
        <p>{t('sandbox.groups.subtitle')}</p>
      </div>
      <div className="sandbox-list">
        {groups.map((g) => (
          <div key={g.name} className="sandbox-list-row">
            <div className="sandbox-list-info">
              <div className="sandbox-list-title">{g.name}</div>
              <div className="sandbox-list-meta">{t('sandbox.groups.members', { count: g.members, posts: g.posts })}</div>
            </div>
            <span className="sandbox-pill">Active</span>
          </div>
        ))}
      </div>
    </div>
  );
}

function ContributionsView({ t }) {
  return (
    <div>
      <div className="sandbox-page-header">
        <h1>{t('sandbox.contributions.title')}</h1>
        <p>{t('sandbox.contributions.subtitle')}</p>
      </div>
      <div className="sandbox-stats-grid">
        <div className="sandbox-stat-card">
          <div className="sandbox-stat-icon">💰</div>
          <div>
            <div className="sandbox-stat-label">{t('sandbox.contributions.totalRaised')}</div>
            <div className="sandbox-stat-value">₹12.4L</div>
          </div>
        </div>
        <div className="sandbox-stat-card">
          <div className="sandbox-stat-icon">🤝</div>
          <div>
            <div className="sandbox-stat-label">{t('sandbox.contributions.donors')}</div>
            <div className="sandbox-stat-value">342</div>
          </div>
        </div>
        <div className="sandbox-stat-card">
          <div className="sandbox-stat-icon">📈</div>
          <div>
            <div className="sandbox-stat-label">{t('sandbox.contributions.avgGift')}</div>
            <div className="sandbox-stat-value">₹3,630</div>
          </div>
        </div>
      </div>
    </div>
  );
}

function CompanyView({ t }) {
  return (
    <div>
      <div className="sandbox-page-header">
        <h1>Company Profile</h1>
        <p>Your company details and hiring team.</p>
      </div>
      <div className="sandbox-card">
        <div className="sandbox-card-header">
          <h2>Company Details</h2>
        </div>
        <div className="sandbox-list">
          <div className="sandbox-list-row">
            <div className="sandbox-list-info">
              <div className="sandbox-list-title">Acme Technologies</div>
              <div className="sandbox-list-meta">IT Services · Bangalore · 500-1000 employees</div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

function PlacementView({ t }) {
  const drives = [
    { name: 'Campus Drive 2026 — TCS', applicants: 120, selected: 45 },
    { name: 'Campus Drive 2026 — Infosys', applicants: 98, selected: 38 },
    { name: 'Campus Drive 2026 — Wipro', applicants: 76, selected: 29 },
  ];
  return (
    <div>
      <div className="sandbox-page-header">
        <h1>Placement Drives</h1>
        <p>Manage campus placement drives and track outcomes.</p>
      </div>
      <div className="sandbox-list">
        {drives.map((d) => (
          <div key={d.name} className="sandbox-list-row">
            <div className="sandbox-list-info">
              <div className="sandbox-list-title">{d.name}</div>
              <div className="sandbox-list-meta">{d.applicants} applicants · {d.selected} selected · {Math.round((d.selected / d.applicants) * 100)}% selection rate</div>
            </div>
            <span className="sandbox-pill">Active</span>
          </div>
        ))}
      </div>
    </div>
  );
}

function AdminView({ t }) {
  return (
    <div>
      <div className="sandbox-page-header">
        <h1>Admin Console</h1>
        <p>User management, moderation, and institution settings.</p>
      </div>
      <div className="sandbox-card">
        <div className="sandbox-card-header">
          <h2>Quick Actions</h2>
        </div>
        <div className="sandbox-list">
          <div className="sandbox-list-row">
            <div className="sandbox-list-info">
              <div className="sandbox-list-title">User Management</div>
              <div className="sandbox-list-meta">Manage users, roles, and permissions</div>
            </div>
            <span className="sandbox-pill">→</span>
          </div>
          <div className="sandbox-list-row">
            <div className="sandbox-list-info">
              <div className="sandbox-list-title">Content Moderation</div>
              <div className="sandbox-list-meta">Review and approve user-generated content</div>
            </div>
            <span className="sandbox-pill">→</span>
          </div>
          <div className="sandbox-list-row">
            <div className="sandbox-list-info">
              <div className="sandbox-list-title">Institution Settings</div>
              <div className="sandbox-list-meta">Branding, email templates, and configuration</div>
            </div>
            <span className="sandbox-pill">→</span>
          </div>
        </div>
      </div>
    </div>
  );
}

function LockedFeatureView({ featureName, icon, t }) {
  return (
    <div>
      <div className="sandbox-page-header">
        <h1>Crown Jewel Feature</h1>
      </div>
      <div className="sandbox-empty">
        <div className="sandbox-empty-icon">{icon}</div>
        <div className="sandbox-empty-title">Premium Feature</div>
        <div className="sandbox-empty-text">{featureName}</div>
      </div>
    </div>
  );
}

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
      <div className="sandbox-page-header">
        <h1>{t('sandbox.export.title')}</h1>
        <p>{t('sandbox.export.subtitle')}</p>
      </div>

      <div className="sandbox-callout">
        <div className="sandbox-callout-icon">✅</div>
        <div>
          <div className="sandbox-callout-title">{t('sandbox.export.noLockin')}</div>
          <div className="sandbox-callout-text">{t('sandbox.export.noLockinText')}</div>
        </div>
      </div>

      <div className="sandbox-list">
        <button
          onClick={() => exportToCSV(
            seedData.alumni_data,
            'forgecircle_alumni_export.csv',
            ['name', 'email', 'graduation_year', 'degree', 'company', 'position', 'city', 'country']
          )}
          className="sandbox-list-row"
          style={{ cursor: 'pointer', width: '100%', textAlign: 'left' }}
        >
          <div className="sandbox-list-info">
            <div className="sandbox-list-title">📥 {t('sandbox.export.exportAlumni')}</div>
            <div className="sandbox-list-meta">{t('sandbox.export.records', { count: (seedData.alumni_data || []).length })}</div>
          </div>
          <span className="sandbox-pill">{t('sandbox.export.download')}</span>
        </button>

        <button
          onClick={() => exportToCSV(
            seedData.events_data,
            'forgecircle_events_export.csv',
            ['name', 'date', 'location', 'attendees', 'type']
          )}
          className="sandbox-list-row"
          style={{ cursor: 'pointer', width: '100%', textAlign: 'left' }}
        >
          <div className="sandbox-list-info">
            <div className="sandbox-list-title">📥 {t('sandbox.export.exportEvents')}</div>
            <div className="sandbox-list-meta">{t('sandbox.export.records', { count: (seedData.events_data || []).length })}</div>
          </div>
          <span className="sandbox-pill">{t('sandbox.export.download')}</span>
        </button>

        <button
          onClick={() => exportToCSV(
            seedData.jobs_data,
            'forgecircle_jobs_export.csv',
            ['title', 'company', 'location', 'type', 'salary', 'applicants']
          )}
          className="sandbox-list-row"
          style={{ cursor: 'pointer', width: '100%', textAlign: 'left' }}
        >
          <div className="sandbox-list-info">
            <div className="sandbox-list-title">📥 {t('sandbox.export.exportJobs')}</div>
            <div className="sandbox-list-meta">{t('sandbox.export.records', { count: (seedData.jobs_data || []).length })}</div>
          </div>
          <span className="sandbox-pill">{t('sandbox.export.download')}</span>
        </button>
      </div>

      {exported && (
        <div className="sandbox-callout">
          <div className="sandbox-callout-icon">✅</div>
          <div>
            <div className="sandbox-callout-title">{t('sandbox.export.downloaded')}</div>
            <div className="sandbox-callout-text">{t('sandbox.export.downloadedText')}</div>
          </div>
        </div>
      )}

      <div className="sandbox-card">
        <div className="sandbox-card-header">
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

function EmptyState({ message }) {
  return (
    <div className="sandbox-empty">
      <div className="sandbox-empty-icon">📭</div>
      <div className="sandbox-empty-title">No data yet</div>
      <div className="sandbox-empty-text">{message}</div>
    </div>
  );
}
