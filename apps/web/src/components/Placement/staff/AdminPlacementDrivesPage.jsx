/**
 * AdminPlacementDrivesPage — Placement Drives list
 * ForgeRouter V4 Phase 1
 */

import React, { useEffect, useState, useMemo } from 'react';
import { Link } from 'react-router-dom';
import {
  AcademicCapIcon,
  ArchiveBoxIcon,
  ArrowPathIcon,
  BuildingOffice2Icon,
  ChevronLeftIcon,
  ChevronRightIcon,
  ClipboardDocumentListIcon,
  MagnifyingGlassIcon,
  PlusIcon,
  RocketLaunchIcon,
} from '@heroicons/react/24/outline';
import { fetchPlacementDrives, archivePlacementDrive, unarchivePlacementDrive } from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';
import StatusBadge from './shared/StatusBadge';
import GlobalSearch from '../../Placement/GlobalSearch';
import { usePermissions } from '../../../hooks/usePermissions';

const PAGE_SIZE = 10;

const RECENT_DRIVES_KEY = 'fc_recent_drives';

export default function AdminPlacementDrivesPage() {
  const [drives, setDrives] = useState([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('open');
  const [page, setPage] = useState(0);
  const [recentDrives, setRecentDrives] = useState([]);
  const [showArchived, setShowArchived] = useState(false);
  const [archivingId, setArchivingId] = useState(null);
  const { showError, showSuccess } = useNotification();

  const loadDrives = async () => {
    setLoading(true);
    const { data, error } = await fetchPlacementDrives();
    if (error) {
      showError('Failed to load placement drives');
    } else {
      setDrives(data || []);
    }
    setLoading(false);
  };

  useEffect(() => {
    loadDrives();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [showError]);

  const handleArchive = async (driveId) => {
    setArchivingId(driveId);
    const { error } = await archivePlacementDrive(driveId);
    setArchivingId(null);
    if (error) {
      showError('Failed to archive drive');
    } else {
      showSuccess('Drive archived');
      loadDrives();
    }
  };

  const handleUnarchive = async (driveId) => {
    setArchivingId(driveId);
    const { error } = await unarchivePlacementDrive(driveId);
    setArchivingId(null);
    if (error) {
      showError('Failed to unarchive drive');
    } else {
      showSuccess('Drive unarchived');
      loadDrives();
    }
  };

  // Read recently viewed drives from localStorage
  useEffect(() => {
    try {
      const raw = localStorage.getItem(RECENT_DRIVES_KEY);
      if (raw) {
        const parsed = JSON.parse(raw);
        if (Array.isArray(parsed)) {
          setRecentDrives(parsed.slice(0, 5));
        }
      }
    } catch {
      // ignore parse errors
    }
  }, []);

  const clearRecentDrives = () => {
    localStorage.removeItem(RECENT_DRIVES_KEY);
    setRecentDrives([]);
  };

  const filtered = useMemo(() => {
    const statusOrder = { open: 0, draft: 1, closed: 2, cancelled: 3 };
    return drives
      .filter((d) => {
        const matchesSearch = !search ||
          d.title?.toLowerCase().includes(search.toLowerCase()) ||
          d.companies?.name?.toLowerCase().includes(search.toLowerCase());
        const matchesStatus = statusFilter === 'all' || d.status === statusFilter;
        const matchesArchive = showArchived || !d.is_deleted;
        return matchesSearch && matchesStatus && matchesArchive;
      })
      .sort((a, b) => {
        // Open drives first, then by created_at desc
        const orderDiff = (statusOrder[a.status] ?? 99) - (statusOrder[b.status] ?? 99);
        if (orderDiff !== 0) return orderDiff;
        return new Date(b.created_at || 0) - new Date(a.created_at || 0);
      });
  }, [drives, search, statusFilter, showArchived]);

  const totalPages = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const currentPage = Math.min(page, totalPages - 1);
  const pageData = filtered.slice(currentPage * PAGE_SIZE, (currentPage + 1) * PAGE_SIZE);
  const driveCounts = useMemo(() => drives.reduce((counts, drive) => {
    if (!drive.is_deleted) counts[drive.status] = (counts[drive.status] || 0) + 1;
    return counts;
  }, { open: 0, draft: 0, closed: 0, cancelled: 0 }), [drives]);

  const resetPage = () => setPage(0);

  // RCA-A3 fix: Defense-in-depth — verify placement staff role at component level.
  // Placement officers are NOT admins — check isPlacementStaff, not isAdminLike.
  const { isPlacementStaff } = usePermissions();
  if (!isPlacementStaff) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  return (
    <div className="mx-auto max-w-7xl space-y-6 px-4 py-5 sm:px-6 lg:px-8">
      <section className="relative overflow-hidden rounded-3xl border border-[var(--fc-border)] bg-[var(--fc-surface)] px-5 py-6 shadow-sm sm:px-7 sm:py-7">
        <div className="absolute -right-16 -top-20 h-52 w-52 rounded-full bg-[var(--fc-primary-soft)] opacity-70" />
        <div className="relative flex flex-col gap-5 xl:flex-row xl:items-center xl:justify-between">
          <div>
            <div className="mb-3 flex items-center gap-2 text-xs font-bold uppercase tracking-[0.16em] text-[var(--fc-primary-text)]">
              <span className="flex h-7 w-7 items-center justify-center rounded-lg bg-[var(--fc-primary-soft)]">
                <RocketLaunchIcon className="h-4 w-4" />
              </span>
              Placement operations
            </div>
            <h1 className="text-3xl font-bold tracking-tight text-[var(--fc-text-heading)]">Placement drives</h1>
            <p className="mt-2 max-w-2xl text-sm leading-6 text-[var(--fc-text-body)]">Coordinate campus hiring from one calm, up-to-date workspace.</p>
          </div>
          <div className="flex flex-col gap-3 sm:flex-row sm:items-center">
          <GlobalSearch />
          <Link
            to="/placement-staff/drives/new"
            className="inline-flex min-h-[44px] items-center justify-center gap-2 rounded-xl bg-[var(--fc-primary)] px-4 py-2.5 text-sm font-semibold text-white shadow-sm transition hover:bg-[var(--fc-primary-hover)] focus:outline-none focus:ring-4 focus:ring-[var(--fc-primary-soft)]"
          >
            <PlusIcon className="h-4 w-4" />
            New drive
          </Link>
        </div>
      </div>
      </section>

      <section className="grid grid-cols-2 gap-3 lg:grid-cols-4" aria-label="Placement drive summary">
        {[
          { label: 'Open now', value: driveCounts.open, icon: RocketLaunchIcon, tone: 'bg-[var(--fc-success-soft)] text-[var(--fc-success-text)] ring-[var(--fc-success-soft)]' },
          { label: 'In draft', value: driveCounts.draft, icon: ClipboardDocumentListIcon, tone: 'bg-[var(--fc-warning-soft)] text-[var(--fc-warning-text)] ring-[var(--fc-warning-soft)]' },
          { label: 'Closed', value: driveCounts.closed, icon: ArchiveBoxIcon, tone: 'bg-[var(--fc-surface-soft)] text-[var(--fc-text-muted)] ring-[var(--fc-border)]' },
          { label: 'Companies', value: new Set(drives.filter((d) => !d.is_deleted && d.companies?.name).map((d) => d.companies.name)).size, icon: BuildingOffice2Icon, tone: 'bg-[var(--fc-primary-soft)] text-[var(--fc-primary-text)] ring-[var(--fc-primary-soft)]' },
        ].map(({ label, value, icon: Icon, tone }) => (
          <div key={label} className="rounded-2xl border border-[var(--fc-border)] bg-[var(--fc-surface)] p-4 shadow-sm">
            <div className={`mb-4 flex h-9 w-9 items-center justify-center rounded-xl ring-1 ${tone}`}><Icon className="h-4 w-4" /></div>
            <p className="text-2xl font-bold tracking-tight text-[var(--fc-text-heading)]">{value}</p>
            <p className="mt-1 text-xs font-medium text-[var(--fc-text-muted)]">{label}</p>
          </div>
        ))}
      </section>

      {/* Recently Viewed Drives */}
      {recentDrives.length > 0 && (
        <div className="rounded-2xl border border-[var(--fc-border)] bg-[var(--fc-surface)] p-4 shadow-sm" data-testid="recent-drives-section">
          <div className="flex items-center justify-between mb-2">
            <h2 className="text-sm font-semibold text-[var(--fc-text-heading)]">Recently viewed</h2>
            <button
              onClick={clearRecentDrives}
              className="text-xs font-medium text-[var(--fc-text-muted)] underline-offset-4 hover:text-[var(--fc-text-heading)] hover:underline"
              data-testid="clear-recent-drives"
            >
              Clear
            </button>
          </div>
          <div className="flex flex-wrap gap-2">
            {recentDrives.map((rd) => {
              // P2-5: Show relative timestamp for recently viewed drives
              const viewedAt = rd.viewed_at ? new Date(rd.viewed_at) : null;
              const relativeTime = viewedAt ? (() => {
                const diffMs = Date.now() - viewedAt.getTime();
                const diffMin = Math.floor(diffMs / 60000);
                if (diffMin < 1) return 'just now';
                if (diffMin < 60) return `${diffMin}m ago`;
                const diffHr = Math.floor(diffMin / 60);
                if (diffHr < 24) return `${diffHr}h ago`;
                const diffDay = Math.floor(diffHr / 24);
                return `${diffDay}d ago`;
              })() : '';
              return (
              <Link
                key={rd.id}
                to={`/placement-staff/drives/${rd.id}`}
                className="inline-flex items-center rounded-full bg-[var(--fc-surface-soft)] px-3 py-1.5 text-xs font-semibold text-[var(--fc-text-body)] transition hover:bg-[var(--fc-primary-soft)] hover:text-[var(--fc-primary-text)]"
                data-testid={`recent-drive-${rd.id}`}
                title={viewedAt ? `Viewed ${relativeTime}` : undefined}
              >
                {rd.title}
                {relativeTime && <span className="ml-1.5 text-[10px] font-normal text-[var(--fc-text-muted)]">{relativeTime}</span>}
              </Link>
              );
            })}
          </div>
        </div>
      )}

      {/* Search & Filter */}
      <section className="rounded-2xl border border-[var(--fc-border)] bg-[var(--fc-surface)] p-3 shadow-sm">
        <div className="flex flex-col gap-3 lg:flex-row">
        <div className="relative min-w-0 flex-1">
          <MagnifyingGlassIcon className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-gray-400" />
          <input
            type="text"
            placeholder="Search by drive title or company..."
            value={search}
            onChange={(e) => { setSearch(e.target.value); resetPage(); }}
            className="min-h-[46px] w-full rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface)] py-2 pl-10 pr-4 text-sm text-[var(--fc-text-heading)] placeholder:text-[var(--fc-text-light)] outline-none transition focus:border-[var(--fc-primary)] focus:ring-4 focus:ring-[var(--fc-primary-soft)]"
            aria-label="Search placement drives"
          />
        </div>
        <select
          value={statusFilter}
          onChange={(e) => { setStatusFilter(e.target.value); resetPage(); }}
          className="min-h-[46px] rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface)] px-3 py-2 text-sm text-[var(--fc-text-body)] outline-none transition focus:border-[var(--fc-primary)] focus:ring-4 focus:ring-[var(--fc-primary-soft)]"
          aria-label="Filter by status"
        >
          <option value="all">All Statuses</option>
          <option value="draft">Draft</option>
          <option value="open">Open</option>
          <option value="closed">Closed</option>
          <option value="cancelled">Cancelled</option>
        </select>
        <label className="inline-flex min-h-[46px] cursor-pointer select-none items-center gap-2 rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface)] px-3 py-2 text-sm font-medium text-[var(--fc-text-body)] transition hover:bg-[var(--fc-surface-soft)]">
          <input
            type="checkbox"
            checked={showArchived}
            onChange={(e) => { setShowArchived(e.target.checked); resetPage(); }}
            className="h-4 w-4 rounded border-gray-300 text-ocean-600 focus:ring-ocean-500"
            aria-label="Show archived drives"
          />
          Show Archived
        </label>
        </div>
      </section>

      {loading ? (
        /* P1-7: Loading skeleton for drives list */
        <div className="space-y-3" data-testid="drives-list-skeleton" role="status" aria-live="polite">
          {[...Array(5)].map((_, i) => (
            <div key={i} className="rounded-2xl border border-[var(--fc-border)] bg-[var(--fc-surface)] p-4 shadow-sm animate-pulse">
              <div className="flex items-center justify-between">
                <div className="space-y-2">
                  <div className="h-4 bg-gray-200 rounded w-1/3" />
                  <div className="h-3 bg-gray-200 rounded w-1/4" />
                </div>
                <div className="h-6 w-20 bg-gray-200 rounded-full" />
              </div>
            </div>
          ))}
        </div>
      ) : (
        <>
          <div className="overflow-hidden rounded-2xl border border-[var(--fc-border)] bg-[var(--fc-surface)] shadow-sm">
            <div className="flex flex-col gap-1 border-b border-[var(--fc-border)] px-5 py-4 sm:flex-row sm:items-center sm:justify-between">
              <div><h2 className="font-semibold text-[var(--fc-text-heading)]">All drives</h2><p className="mt-0.5 text-xs text-[var(--fc-text-muted)]">{filtered.length} matching {filtered.length === 1 ? 'drive' : 'drives'}</p></div>
              {(search || statusFilter !== 'open' || showArchived) && <button onClick={() => { setSearch(''); setStatusFilter('open'); setShowArchived(false); resetPage(); }} className="inline-flex items-center gap-1.5 self-start text-xs font-semibold text-[var(--fc-primary-text)] hover:underline sm:self-auto"><ArrowPathIcon className="h-3.5 w-3.5" />Reset filters</button>}
            </div>
            <div className="overflow-x-auto">
              <table className="min-w-full divide-y divide-gray-200">
                <thead className="bg-[var(--fc-surface-soft)]">
                  <tr>
                    <th scope="col" className="px-6 py-3.5 text-left text-[11px] font-bold uppercase tracking-[0.12em] text-[var(--fc-text-muted)]">Drive</th>
                    <th scope="col" className="px-6 py-3.5 text-left text-[11px] font-bold uppercase tracking-[0.12em] text-[var(--fc-text-muted)]">Company</th>
                    <th scope="col" className="px-6 py-3.5 text-left text-[11px] font-bold uppercase tracking-[0.12em] text-[var(--fc-text-muted)]">Cycle</th>
                    <th scope="col" className="px-6 py-3.5 text-left text-[11px] font-bold uppercase tracking-[0.12em] text-[var(--fc-text-muted)]">Type</th>
                    <th scope="col" className="px-6 py-3.5 text-left text-[11px] font-bold uppercase tracking-[0.12em] text-[var(--fc-text-muted)]">Status</th>
                    <th scope="col" className="px-6 py-3.5 text-right text-[11px] font-bold uppercase tracking-[0.12em] text-[var(--fc-text-muted)]">Actions</th>
                  </tr>
                </thead>
                <tbody className="bg-white divide-y divide-gray-200">
                  {pageData.length === 0 && (
                    <tr>
                      <td colSpan={6} className="px-6 py-14 text-center">
                        {filtered.length === 0 ? (
                          <div>
                            <div className="mx-auto mb-4 flex h-11 w-11 items-center justify-center rounded-2xl bg-[var(--fc-primary-soft)] text-[var(--fc-primary-text)]"><RocketLaunchIcon className="h-5 w-5" /></div>
                            <p className="mb-4 text-sm text-[var(--fc-text-muted)]">No placement drives found.</p>
                            <Link
                              to="/placement-staff/drives/new"
                              className="inline-flex min-h-[44px] items-center gap-2 rounded-xl bg-[var(--fc-primary)] px-4 py-2 text-sm font-semibold text-white hover:bg-[var(--fc-primary-hover)]"
                            >
                              Create your first drive
                            </Link>
                          </div>
                        ) : (
                          <div className="text-center py-6" role="status">
                            <ArchiveBoxIcon className="h-10 w-10 mx-auto text-gray-300 mb-2" aria-hidden="true" />
                            <p className="text-sm text-gray-500">No results on this page.</p>
                            <p className="text-xs text-gray-400 mt-1">Try adjusting your filters or search query.</p>
                          </div>
                        )}
                      </td>
                    </tr>
                  )}
                  {pageData.map((drive) => {
                    const isArchived = !!drive.is_deleted;
                    return (
                    <tr key={drive.id} className={`${isArchived ? 'bg-slate-50 opacity-70' : 'hover:bg-[var(--fc-primary-soft)]/30'} transition-colors`}>
                      <td className="px-6 py-4 whitespace-nowrap">
                        <div className="flex items-center">
                          <span className="mr-3 flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-[var(--fc-primary-soft)] text-[var(--fc-primary-text)]"><AcademicCapIcon className="h-4 w-4" /></span>
                          <div>
                            <div className="flex items-center gap-2 text-sm font-semibold text-[var(--fc-text-heading)]">
                              {drive.title}
                              {isArchived && (
                                <span className="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium bg-gray-200 text-gray-600" data-testid={`archived-badge-${drive.id}`}>
                                  Archived
                                </span>
                              )}
                            </div>
                            {drive.created_by && (
                              <div className="mt-0.5 text-xs text-[var(--fc-text-muted)]">Created by {drive.created_by}</div>
                            )}
                          </div>
                        </div>
                      </td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm font-medium text-[var(--fc-text-body)]">{drive.companies?.name || '—'}</td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm text-[var(--fc-text-muted)]"><span>{drive.academic_year || '—'}</span><span className="mx-1.5 text-[var(--fc-text-light)]">·</span><span className="capitalize">{drive.season || '—'}</span></td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm capitalize text-[var(--fc-text-muted)]">{drive.drive_type || '—'}</td>
                      <td className="px-6 py-4 whitespace-nowrap"><StatusBadge status={drive.status} /></td>
                      <td className="px-6 py-4 whitespace-nowrap text-right text-sm font-medium">
                        <div className="flex justify-end gap-3">
                        <Link to={`/placement-staff/drives/${drive.id}`} className="text-[var(--fc-primary-text)] hover:underline">View</Link>
                        <Link to={`/placement-staff/drives/${drive.id}/edit`} className="text-[var(--fc-primary-text)] hover:underline">Edit</Link>
                        <Link to={`/placement-staff/drives/${drive.id}/link-jobs`} className="text-[var(--fc-primary-text)] hover:underline">Link Jobs</Link>
                        <Link
                          to={`/placement-staff/drives/new?clone=${drive.id}`}
                          className="text-[var(--fc-text-muted)] hover:text-[var(--fc-text-heading)] hover:underline"
                          data-testid={`clone-drive-${drive.id}`}
                        >
                          Clone
                        </Link>
                        {isArchived ? (
                          <button
                            onClick={() => handleUnarchive(drive.id)}
                            disabled={archivingId === drive.id}
                            className="text-[var(--fc-primary-text)] hover:underline disabled:cursor-not-allowed disabled:opacity-50"
                            data-testid={`unarchive-drive-${drive.id}`}
                          >
                            {archivingId === drive.id ? '…' : 'Unarchive'}
                          </button>
                        ) : (
                          <button
                            onClick={() => handleArchive(drive.id)}
                            disabled={archivingId === drive.id}
                            className="text-[var(--fc-text-muted)] hover:text-[var(--fc-text-heading)] hover:underline disabled:cursor-not-allowed disabled:opacity-50"
                            data-testid={`archive-drive-${drive.id}`}
                          >
                            {archivingId === drive.id ? '…' : 'Archive'}
                          </button>
                        )}
                        </div></td>
                    </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </div>

          {/* Pagination */}
          {filtered.length > 0 && (
            <div className="flex flex-col gap-3 px-1 sm:flex-row sm:items-center sm:justify-between">
              <p className="text-sm text-[var(--fc-text-muted)]">
                Showing {currentPage * PAGE_SIZE + 1}–{Math.min((currentPage + 1) * PAGE_SIZE, filtered.length)} of {filtered.length}
              </p>
              <div className="flex items-center gap-2">
                <button
                  onClick={() => setPage(p => Math.max(0, p - 1))}
                  disabled={currentPage === 0}
                  className="inline-flex min-h-[42px] items-center rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface)] px-3 py-2 text-sm font-semibold text-[var(--fc-text-body)] hover:bg-[var(--fc-surface-soft)] disabled:cursor-not-allowed disabled:opacity-50"
                  aria-label="Previous page"
                >
                  <ChevronLeftIcon className="h-4 w-4 mr-1" />
                  Prev
                </button>
                <span className="px-2 text-sm text-[var(--fc-text-muted)]">
                  Page {currentPage + 1} of {totalPages}
                </span>
                <button
                  onClick={() => setPage(p => Math.min(totalPages - 1, p + 1))}
                  disabled={currentPage >= totalPages - 1}
                  className="inline-flex min-h-[42px] items-center rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface)] px-3 py-2 text-sm font-semibold text-[var(--fc-text-body)] hover:bg-[var(--fc-surface-soft)] disabled:cursor-not-allowed disabled:opacity-50"
                  aria-label="Next page"
                >
                  Next
                  <ChevronRightIcon className="h-4 w-4 ml-1" />
                </button>
              </div>
            </div>
          )}
        </>
      )}
    </div>
  );
}
