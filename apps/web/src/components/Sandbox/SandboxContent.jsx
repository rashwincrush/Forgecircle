/**
 * SandboxContent — Main content area for the sandbox shell.
 *
 * Renders different views based on the active feature:
 *   - dashboard: Overview with stats
 *   - directory: Alumni directory (seeded data)
 *   - events: Events list (seeded data)
 *   - jobs: Job board (seeded data)
 *   - mentorship: Mentorship connections (seeded data)
 *   - news: News & announcements (seeded data)
 *   - export: Data export section (working CSV export)
 */

import React, { useState } from 'react';

export default function SandboxContent({
  activeFeature,
  seedData,
  activeRole,
  activeLocale,
  discipline,
  sessionToken,
  onTrackActivity,
}) {

  if (!seedData) {
    return (
      <div className="flex items-center justify-center h-full py-20">
        <div className="spinner spinner-lg" aria-hidden="true" />
      </div>
    );
  }

  switch (activeFeature) {
    case 'dashboard':
      return <DashboardView seedData={seedData} discipline={discipline} />;
    case 'directory':
      return <DirectoryView alumni={seedData.alumni_data || []} />;
    case 'events':
      return <EventsView events={seedData.events_data || []} />;
    case 'jobs':
      return <JobsView jobs={seedData.jobs_data || []} />;
    case 'mentorship':
      return <MentorshipView mentors={seedData.mentorship_data || []} />;
    case 'news':
      return <NewsView news={seedData.news_data || []} />;
    case 'export':
      return <ExportView seedData={seedData} onTrackActivity={onTrackActivity} />;
    default:
      return <DashboardView seedData={seedData} discipline={discipline} />;
  }
}

function DashboardView({ seedData, discipline }) {
  const stats = [
    { label: 'Alumni', value: (seedData.alumni_data || []).length, icon: '🎓' },
    { label: 'Events', value: (seedData.events_data || []).length, icon: '📅' },
    { label: 'Jobs', value: (seedData.jobs_data || []).length, icon: '💼' },
    { label: 'Mentors', value: (seedData.mentorship_data || []).length, icon: '🤝' },
  ];

  return (
    <div className="p-6">
      <h1 className="text-2xl font-bold text-gray-900 mb-2">Dashboard</h1>
      <p className="text-gray-600 mb-6">
        Welcome to your sandbox. This is the real ForgeCircle dashboard with seeded data.
      </p>

      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-8">
        {stats.map((stat) => (
          <div key={stat.label} className="rounded-xl border border-gray-200 bg-white p-5">
            <div className="flex items-center justify-between mb-2">
              <span className="text-2xl">{stat.icon}</span>
              <span className="text-2xl font-bold text-gray-900">{stat.value}</span>
            </div>
            <p className="text-sm text-gray-500">{stat.label}</p>
          </div>
        ))}
      </div>

      <div className="rounded-xl border border-blue-200 bg-blue-50 p-4">
        <div className="flex items-start gap-3">
          <span className="text-xl">💡</span>
          <div>
            <p className="font-semibold text-blue-800">Guided Tour Active</p>
            <p className="text-sm text-blue-700">
              Follow the tour callouts to explore each feature. You can also
              click any sidebar item to explore freely.
            </p>
          </div>
        </div>
      </div>
    </div>
  );
}

function DirectoryView({ alumni }) {
  return (
    <div className="p-6">
      <h1 className="text-2xl font-bold text-gray-900 mb-4">Alumni Directory</h1>
      <p className="text-gray-600 mb-6">
        {alumni.length} alumni profiles in your sandbox.
      </p>

      {alumni.length === 0 ? (
        <EmptyState message="No alumni data seeded yet for this discipline/language." />
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
          {alumni.slice(0, 50).map((alumnus, i) => (
            <div key={i} className="rounded-xl border border-gray-200 bg-white p-4">
              <div className="flex items-center gap-3">
                <div className="h-10 w-10 rounded-full bg-gradient-to-br from-blue-400 to-blue-600 flex items-center justify-center text-white font-semibold text-sm">
                  {(alumnus.name || '??').charAt(0)}
                </div>
                <div className="min-w-0 flex-1">
                  <p className="font-medium text-gray-900 truncate">{alumnus.name}</p>
                  <p className="text-xs text-gray-500 truncate">
                    {alumnus.graduation_year} · {alumnus.degree}
                  </p>
                </div>
              </div>
              {alumnus.company && (
                <p className="text-sm text-gray-600 mt-2 truncate">
                  💼 {alumnus.position} at {alumnus.company}
                </p>
              )}
              {alumnus.city && (
                <p className="text-xs text-gray-400 mt-1">📍 {alumnus.city}, {alumnus.country}</p>
              )}
            </div>
          ))}
        </div>
      )}

      {/* Data Isolation Proof Callout */}
      <div className="mt-6 rounded-xl border border-green-200 bg-green-50 p-4">
        <div className="flex items-start gap-3">
          <span className="text-xl">🔒</span>
          <div>
            <p className="font-semibold text-green-800">Your data is isolated</p>
            <p className="text-sm text-green-700">
              This sandbox has {alumni.length} alumni. No other institution can see them.
              Row-Level Security (RLS) ensures complete data isolation between tenants.
            </p>
          </div>
        </div>
      </div>
    </div>
  );
}

function EventsView({ events }) {
  return (
    <div className="p-6">
      <h1 className="text-2xl font-bold text-gray-900 mb-4">Events</h1>
      <p className="text-gray-600 mb-6">{events.length} events in your sandbox.</p>

      {events.length === 0 ? (
        <EmptyState message="No events seeded yet." />
      ) : (
        <div className="space-y-3">
          {events.map((event, i) => (
            <div key={i} className="rounded-xl border border-gray-200 bg-white p-4 flex items-center gap-4">
              <div className="h-12 w-12 rounded-lg bg-blue-100 flex flex-col items-center justify-center text-blue-700 flex-shrink-0">
                <span className="text-xs font-semibold">{event.date?.split(' ')[0] || 'TBD'}</span>
              </div>
              <div className="flex-1 min-w-0">
                <p className="font-medium text-gray-900">{event.name}</p>
                <p className="text-sm text-gray-500 truncate">
                  {event.date} · {event.location} · {event.attendees} attendees
                </p>
              </div>
              <span className="text-xs rounded-full px-2 py-1 bg-gray-100 text-gray-600">
                {event.type}
              </span>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

function JobsView({ jobs }) {
  return (
    <div className="p-6">
      <h1 className="text-2xl font-bold text-gray-900 mb-4">Job Board</h1>
      <p className="text-gray-600 mb-6">{jobs.length} job postings in your sandbox.</p>

      {jobs.length === 0 ? (
        <EmptyState message="No jobs seeded yet." />
      ) : (
        <div className="space-y-3">
          {jobs.map((job, i) => (
            <div key={i} className="rounded-xl border border-gray-200 bg-white p-4">
              <div className="flex items-start justify-between gap-4">
                <div className="min-w-0 flex-1">
                  <p className="font-medium text-gray-900">{job.title}</p>
                  <p className="text-sm text-gray-600">{job.company}</p>
                  <p className="text-xs text-gray-400 mt-1">
                    {job.location} · {job.type} · {job.salary || 'Salary not specified'}
                  </p>
                </div>
                <span className="text-xs rounded-full px-2 py-1 bg-green-100 text-green-700 flex-shrink-0">
                  {job.applicants || 0} applicants
                </span>
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

function MentorshipView({ mentors }) {
  return (
    <div className="p-6">
      <h1 className="text-2xl font-bold text-gray-900 mb-4">Mentorship</h1>
      <p className="text-gray-600 mb-6">{mentors.length} mentorship connections in your sandbox.</p>

      {mentors.length === 0 ? (
        <EmptyState message="No mentorship connections seeded yet." />
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          {mentors.map((mentor, i) => (
            <div key={i} className="rounded-xl border border-gray-200 bg-white p-4">
              <div className="flex items-center gap-3 mb-2">
                <div className="h-10 w-10 rounded-full bg-gradient-to-br from-purple-400 to-purple-600 flex items-center justify-center text-white font-semibold text-sm">
                  {(mentor.mentor_name || '??').charAt(0)}
                </div>
                <div>
                  <p className="font-medium text-gray-900">{mentor.mentor_name}</p>
                  <p className="text-xs text-gray-500">{mentor.expertise}</p>
                </div>
              </div>
              <p className="text-sm text-gray-600">
                Mentoring: <span className="font-medium">{mentor.mentee_name}</span>
              </p>
              <p className="text-xs text-gray-400 mt-1">{mentor.sessions} sessions completed</p>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

function NewsView({ news }) {
  return (
    <div className="p-6">
      <h1 className="text-2xl font-bold text-gray-900 mb-4">News & Announcements</h1>

      {news.length === 0 ? (
        <EmptyState message="No news items seeded yet." />
      ) : (
        <div className="space-y-4">
          {news.map((item, i) => (
            <div key={i} className="rounded-xl border border-gray-200 bg-white p-5">
              <p className="text-xs text-gray-400 mb-1">{item.date}</p>
              <h3 className="font-semibold text-gray-900 mb-2">{item.title}</h3>
              <p className="text-sm text-gray-600">{item.content}</p>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

function ExportView({ seedData, onTrackActivity }) {
  const [exported, setExported] = useState(false);

  const exportToCSV = (data, filename, headers) => {
    if (!data || data.length === 0) return;
    const csvHeaders = headers.join(',');
    const csvRows = data.map((row) =>
      headers.map((h) => {
        const val = row[h] || '';
        // Escape quotes and wrap in quotes if contains comma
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
    <div className="p-6">
      <h1 className="text-2xl font-bold text-gray-900 mb-2">Your Data, Always</h1>
      <p className="text-gray-600 mb-6">
        Your alumni data is YOUR data. Here's proof — export it right now.
      </p>

      <div className="rounded-xl border border-green-200 bg-green-50 p-4 mb-6">
        <div className="flex items-start gap-3">
          <span className="text-xl">✅</span>
          <div>
            <p className="font-semibold text-green-800">No lock-in. Ever.</p>
            <p className="text-sm text-green-700">
              Export all data to CSV anytime — no fee, no ticket, no waiting.
              Full API access included in every plan.
            </p>
          </div>
        </div>
      </div>

      <div className="space-y-3">
        <button
          onClick={() => exportToCSV(
            seedData.alumni_data,
            'forgecircle_alumni_export.csv',
            ['name', 'email', 'graduation_year', 'degree', 'company', 'position', 'city', 'country']
          )}
          className="w-full flex items-center justify-between rounded-xl border border-gray-200 bg-white p-4 hover:border-blue-500 hover:shadow-md transition-all"
        >
          <div className="flex items-center gap-3">
            <span className="text-2xl">📥</span>
            <div className="text-left">
              <p className="font-semibold text-gray-900">Export Alumni to CSV</p>
              <p className="text-sm text-gray-500">
                {(seedData.alumni_data || []).length} records · Downloads instantly
              </p>
            </div>
          </div>
          <span className="text-blue-600 font-medium">Download →</span>
        </button>

        <button
          onClick={() => exportToCSV(
            seedData.events_data,
            'forgecircle_events_export.csv',
            ['name', 'date', 'location', 'attendees', 'type']
          )}
          className="w-full flex items-center justify-between rounded-xl border border-gray-200 bg-white p-4 hover:border-blue-500 hover:shadow-md transition-all"
        >
          <div className="flex items-center gap-3">
            <span className="text-2xl">📥</span>
            <div className="text-left">
              <p className="font-semibold text-gray-900">Export Events to CSV</p>
              <p className="text-sm text-gray-500">
                {(seedData.events_data || []).length} records · Downloads instantly
              </p>
            </div>
          </div>
          <span className="text-blue-600 font-medium">Download →</span>
        </button>

        <button
          onClick={() => exportToCSV(
            seedData.jobs_data,
            'forgecircle_jobs_export.csv',
            ['title', 'company', 'location', 'type', 'salary', 'applicants']
          )}
          className="w-full flex items-center justify-between rounded-xl border border-gray-200 bg-white p-4 hover:border-blue-500 hover:shadow-md transition-all"
        >
          <div className="flex items-center gap-3">
            <span className="text-2xl">📥</span>
            <div className="text-left">
              <p className="font-semibold text-gray-900">Export Jobs to CSV</p>
              <p className="text-sm text-gray-500">
                {(seedData.jobs_data || []).length} records · Downloads instantly
              </p>
            </div>
          </div>
          <span className="text-blue-600 font-medium">Download →</span>
        </button>
      </div>

      {exported && (
        <div className="mt-4 rounded-xl bg-green-50 border border-green-200 p-4">
          <p className="text-sm text-green-700">
            ✅ File downloaded! Open it in Excel or Google Sheets — your data is in standard CSV format.
            This is the same export you get in the paid platform. No fees, no restrictions.
          </p>
        </div>
      )}

      {/* API Access Preview */}
      <div className="mt-6 rounded-xl border border-gray-200 bg-gray-900 p-4">
        <p className="text-sm font-semibold text-white mb-2">API Access Preview</p>
        <pre className="text-xs text-gray-300 overflow-x-auto">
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
    <div className="rounded-xl border border-dashed border-gray-300 bg-gray-50 p-12 text-center">
      <span className="text-4xl block mb-3">📭</span>
      <p className="text-gray-500">{message}</p>
      <p className="text-xs text-gray-400 mt-2">
        This is what day 1 looks like — before you import your alumni data.
      </p>
    </div>
  );
}
