/**
 * AdminPlacementDrivesPage — Placement Drives list
 * FADOS V4 Phase 1
 */

import React, { useEffect, useState, useMemo } from 'react';
import { Link } from 'react-router-dom';
import { AcademicCapIcon, MagnifyingGlassIcon, ChevronLeftIcon, ChevronRightIcon } from '@heroicons/react/24/outline';
import { fetchPlacementDrives, archivePlacementDrive, unarchivePlacementDrive } from '../../../api/placementApi';
import { useNotification } from '../../../hooks/useNotification';
import StatusBadge from './shared/StatusBadge';
import GlobalSearch from '../../Placement/GlobalSearch';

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

  const resetPage = () => setPage(0);

  return (
    <div className="container mx-auto p-4">
      <div className="flex flex-col sm:flex-row gap-3 items-stretch sm:items-center justify-between mb-6">
        <h1 className="text-2xl font-bold text-gray-900">Placement Drives</h1>
        <div className="flex gap-3 items-center">
          <GlobalSearch />
          <Link
            to="/admin/placement-drives/new"
            className="inline-flex items-center px-4 py-2 min-h-[44px] border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-ocean-600 hover:bg-ocean-700"
          >
            Create Drive
          </Link>
        </div>
      </div>

      {/* Recently Viewed Drives */}
      {recentDrives.length > 0 && (
        <div className="mb-4 bg-white rounded-lg shadow p-4" data-testid="recent-drives-section">
          <div className="flex items-center justify-between mb-2">
            <h2 className="text-sm font-semibold text-gray-700">Recently Viewed</h2>
            <button
              onClick={clearRecentDrives}
              className="text-xs text-gray-500 hover:text-gray-700 underline"
              data-testid="clear-recent-drives"
            >
              Clear
            </button>
          </div>
          <div className="flex flex-wrap gap-2">
            {recentDrives.map((rd) => (
              <Link
                key={rd.id}
                to={`/admin/placement-drives/${rd.id}`}
                className="inline-flex items-center px-3 py-1.5 rounded-full text-xs font-medium bg-gray-100 text-gray-700 hover:bg-gray-200"
                data-testid={`recent-drive-${rd.id}`}
              >
                {rd.title}
              </Link>
            ))}
          </div>
        </div>
      )}

      {/* Search & Filter */}
      <div className="mb-4 flex flex-col sm:flex-row gap-3">
        <div className="relative flex-1">
          <MagnifyingGlassIcon className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-gray-400" />
          <input
            type="text"
            placeholder="Search by drive title or company..."
            value={search}
            onChange={(e) => { setSearch(e.target.value); resetPage(); }}
            className="w-full pl-10 pr-4 py-2 min-h-[44px] rounded-lg border border-gray-300 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
            aria-label="Search placement drives"
          />
        </div>
        <select
          value={statusFilter}
          onChange={(e) => { setStatusFilter(e.target.value); resetPage(); }}
          className="px-3 py-2 min-h-[44px] rounded-lg border border-gray-300 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
          aria-label="Filter by status"
        >
          <option value="all">All Statuses</option>
          <option value="draft">Draft</option>
          <option value="open">Open</option>
          <option value="closed">Closed</option>
          <option value="cancelled">Cancelled</option>
        </select>
        <label className="inline-flex items-center gap-2 px-3 py-2 min-h-[44px] rounded-lg border border-gray-300 text-sm text-gray-700 bg-white cursor-pointer select-none">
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

      {loading ? (
        <div className="flex justify-center py-12">
          <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
        </div>
      ) : (
        <>
          <div className="bg-white rounded-lg shadow overflow-hidden">
            <div className="overflow-x-auto">
              <table className="min-w-full divide-y divide-gray-200">
                <thead className="bg-gray-50">
                  <tr>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Drive</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Company</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Academic Year</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Season</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Type</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Status</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Actions</th>
                  </tr>
                </thead>
                <tbody className="bg-white divide-y divide-gray-200">
                  {pageData.length === 0 && (
                    <tr>
                      <td colSpan={7} className="px-6 py-12 text-center">
                        {filtered.length === 0 ? (
                          <div>
                            <p className="text-gray-500 mb-4">No placement drives found.</p>
                            <Link
                              to="/admin/placement-drives/new"
                              className="inline-flex items-center px-4 py-2 min-h-[44px] border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-ocean-600 hover:bg-ocean-700"
                            >
                              Create your first drive
                            </Link>
                          </div>
                        ) : (
                          <p className="text-gray-500">No results on this page.</p>
                        )}
                      </td>
                    </tr>
                  )}
                  {pageData.map((drive) => {
                    const isArchived = !!drive.is_deleted;
                    return (
                    <tr key={drive.id} className={isArchived ? 'bg-gray-50 opacity-60' : ''}>
                      <td className="px-6 py-4 whitespace-nowrap">
                        <div className="flex items-center">
                          <AcademicCapIcon className="h-5 w-5 text-gray-400 mr-2" />
                          <div>
                            <div className="text-sm font-medium text-gray-900 flex items-center gap-2">
                              {drive.title}
                              {isArchived && (
                                <span className="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium bg-gray-200 text-gray-600" data-testid={`archived-badge-${drive.id}`}>
                                  Archived
                                </span>
                              )}
                            </div>
                            {drive.created_by && (
                              <div className="text-xs text-gray-400 mt-0.5">Created by: {drive.created_by}</div>
                            )}
                          </div>
                        </div>
                      </td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{drive.companies?.name || '—'}</td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{drive.academic_year || '—'}</td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500 capitalize">{drive.season || '—'}</td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500 capitalize">{drive.drive_type || '—'}</td>
                      <td className="px-6 py-4 whitespace-nowrap"><StatusBadge status={drive.status} /></td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm font-medium">
                        <Link to={`/admin/placement-drives/${drive.id}`} className="text-ocean-600 hover:text-ocean-900 mr-4">View</Link>
                        <Link to={`/admin/placement-drives/${drive.id}/edit`} className="text-ocean-600 hover:text-ocean-900 mr-4">Edit</Link>
                        <Link to={`/admin/placement-drives/${drive.id}/link-jobs`} className="text-ocean-600 hover:text-ocean-900 mr-4">Link Jobs</Link>
                        <Link
                          to={`/admin/placement-drives/new?clone=${drive.id}`}
                          className="text-gray-600 hover:text-gray-900 mr-4"
                          data-testid={`clone-drive-${drive.id}`}
                        >
                          Clone
                        </Link>
                        {isArchived ? (
                          <button
                            onClick={() => handleUnarchive(drive.id)}
                            disabled={archivingId === drive.id}
                            className="text-ocean-600 hover:text-ocean-900 disabled:opacity-50 disabled:cursor-not-allowed"
                            data-testid={`unarchive-drive-${drive.id}`}
                          >
                            {archivingId === drive.id ? '…' : 'Unarchive'}
                          </button>
                        ) : (
                          <button
                            onClick={() => handleArchive(drive.id)}
                            disabled={archivingId === drive.id}
                            className="text-gray-600 hover:text-gray-900 disabled:opacity-50 disabled:cursor-not-allowed"
                            data-testid={`archive-drive-${drive.id}`}
                          >
                            {archivingId === drive.id ? '…' : 'Archive'}
                          </button>
                        )}
                      </td>
                    </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </div>

          {/* Pagination */}
          {filtered.length > 0 && (
            <div className="mt-4 flex items-center justify-between">
              <p className="text-sm text-gray-500">
                Showing {currentPage * PAGE_SIZE + 1}–{Math.min((currentPage + 1) * PAGE_SIZE, filtered.length)} of {filtered.length}
              </p>
              <div className="flex items-center gap-2">
                <button
                  onClick={() => setPage(p => Math.max(0, p - 1))}
                  disabled={currentPage === 0}
                  className="inline-flex items-center px-3 py-2 min-h-[44px] rounded-lg border border-gray-300 text-sm font-medium text-gray-700 bg-white hover:bg-gray-50 disabled:opacity-50 disabled:cursor-not-allowed"
                  aria-label="Previous page"
                >
                  <ChevronLeftIcon className="h-4 w-4 mr-1" />
                  Prev
                </button>
                <span className="text-sm text-gray-500 px-2">
                  Page {currentPage + 1} of {totalPages}
                </span>
                <button
                  onClick={() => setPage(p => Math.min(totalPages - 1, p + 1))}
                  disabled={currentPage >= totalPages - 1}
                  className="inline-flex items-center px-3 py-2 min-h-[44px] rounded-lg border border-gray-300 text-sm font-medium text-gray-700 bg-white hover:bg-gray-50 disabled:opacity-50 disabled:cursor-not-allowed"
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
