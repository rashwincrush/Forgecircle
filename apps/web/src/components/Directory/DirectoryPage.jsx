import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { supabase } from '../../utils/supabase';
import DirectoryGrid from './DirectoryGrid';
import DirectoryMetricCards from './DirectoryMetricCards';
import DirectoryFilterPanel from './DirectoryFilterPanel';
import { useConnectionsRealtime } from '../../hooks/useConnectionsRealtime';
import { FunnelIcon, XMarkIcon, MagnifyingGlassIcon, UsersIcon, LinkIcon, ShareIcon, UserPlusIcon, BookmarkIcon } from '@heroicons/react/24/outline';
import { useAuth } from '../../contexts/AuthContext';
import useDirectorySecure from '../../hooks/useDirectorySecure';
import useRoleCounts from '../../hooks/useRoleCounts';
import useBookmarks from '../../hooks/useBookmarks';
import { ErrorState, PartialResultsBanner } from '../shared/ListStates';
import { ErrorBoundary } from '../shared/ErrorBoundary';
import ConnectionsPanel from '../Messages/ConnectionsPanel';
import logger from '../../utils/logger';
import './directory-theme.css';

export default function DirectoryPage() {
  const navigate = useNavigate();
  const { t } = useTranslation();
  const { isBlocked } = useAuth();
  const [me, setMe] = useState(null);
  // Profiles now come from RPC-only hook via `dataset`
  const [relMap, setRelMap] = useState(new Map());
  const [counts, setCounts] = useState({ received: 0, sent: 0, connected: 0 });
  const [activeFilter] = useState('alumni');
  // FC-UI-14: Directory / My Connections / Favorites view switcher
  const [directoryView, setDirectoryView] = useState('directory'); // 'directory' | 'connections' | 'favorites'
  // Search & pagination
  const [searchTerm, setSearchTerm] = useState('');
  const [debouncedSearch, setDebouncedSearch] = useState('');
  const [currentPage, setCurrentPage] = useState(1);
  const [itemsPerPage, setItemsPerPage] = useState(24);
  // total is derived from filtered results later
  // Sort & Filters
  const [sortBy, setSortBy] = useState('full_name,asc');
  const [showFilters, setShowFilters] = useState(false);
  const filterButtonRef = useRef(null);
  const [filters, setFilters] = useState({
    mentorsOnly: false,
    batchYears: [],
    locations: [],
    departments: [],
    degrees: [],
    connectionState: '', // '', 'connected', 'open', 'incoming', 'sent'
  });
  // View mode: grid or list
  const [viewMode, setViewMode] = useState('grid');
  // Approved mentor IDs (fetched from existing `mentors` table — no new RPC needed)
  const [approvedMentorIds, setApprovedMentorIds] = useState(new Set());
  // Guard to avoid effect loop when rels arrive
  const [relsLoaded, setRelsLoaded] = useState(false);
  // Aggregated education text for search (from v_profile_degrees_education)
  const [educationSearchById, setEducationSearchById] = useState(new Map());

  // Ensure page starts at the top when navigating from dashboard/other routes
  useEffect(() => {
    if (typeof window !== 'undefined') {
      window.scrollTo({ top: 0, left: 0, behavior: 'auto' });
    }
    const main = document.getElementById('main-content');
    if (main) {
      try {
        if (typeof main.scrollTo === 'function') {
          main.scrollTo({ top: 0, left: 0, behavior: 'auto' });
        } else {
          main.scrollTop = 0;
        }
      } catch (_) {
        // best-effort only; ignore failures
      }
    }
  }, []);

  // Load current user once
  useEffect(() => {
    (async () => {
      const { data: { user }, error } = await supabase.auth.getUser();
      if (!error && user) setMe(user);
    })();
  }, []);

  // IDs to show when a chip is active (received/sent/connected)
  const tabIds = useMemo(() => {
    if (activeFilter === 'alumni' || activeFilter === 'students') return [];
    const arr = Array.from(relMap.entries());
    const filtered = arr
      .filter(([id, rel]) => {
        if (!rel) return false;
        if (activeFilter === 'received') return rel.status === 'pending' && rel.pending_side === 'received';
        if (activeFilter === 'sent') return rel.status === 'pending' && rel.pending_side === 'sent';
        if (activeFilter === 'connected') return ['accepted', 'connected'].includes(rel.status);
        return false;
      })
      .map(([id]) => id);
    // Stable order by name will be applied in the query
    return filtered;
  }, [activeFilter, relMap]);

  // Role-aware flags from auth; directory data always comes from secure RPC now
  const { isAdmin, getUserRole } = useAuth();
  const role = getUserRole ? getUserRole() : 'alumni';

  // Localized labels for connection-state filter chips
  const connectionStateLabels = {
    connected: t('directory.connectionStateConnected'),
    open: t('directory.connectionStateOpen'),
    incoming: t('directory.connectionStateIncoming'),
    sent: t('directory.connectionStateSent'),
  };

  // FC-013: Favorites tab — fetch bookmarked profiles
  const { bookmarks, loading: bookmarksLoading, error: bookmarksError, reload: reloadBookmarks } = useBookmarks(!!me);

  // Role-based counts for Alumni / Students / Employers
  const { displayCounts: roleCounts } = useRoleCounts();

  const maxRoleCount = useMemo(() => {
    const alumniCount = Number(roleCounts?.alumni || 0);
    const studentCount = Number(roleCounts?.students || 0);
    const employerCount = isAdmin ? Number(roleCounts?.employers || 0) : 0;
    return alumniCount + studentCount + employerCount;
  }, [roleCounts?.alumni, roleCounts?.students, roleCounts?.employers, isAdmin]);

  // Directory data via secure RPC (get_directory_profiles_secure)
  const {
    data: secureRows,
    totalCount,
    loading: dirLoading,
    error: dirError,
    refresh: refreshDirectory,
  } = useDirectorySecure({
    search: debouncedSearch,
    page: currentPage,
    pageSize: itemsPerPage,
    sortBy,
  });

  // Use hook loading directly
  const loading = dirLoading;

  const getNormalizedProfileRole = useCallback((raw = {}) => {
    return String(raw.role || raw.user_role || raw.app_role || '')
      .toLowerCase()
      .trim();
  }, []);

  // Helper predicates that categorize profiles by role; backend RPC enforces visibility/approval rules
  const isAlumniProfile = useCallback((raw = {}) => {
    const normalizedRole = getNormalizedProfileRole(raw);
    if (raw.is_employer || normalizedRole === 'employer') return false;
    if (normalizedRole === 'student' || normalizedRole === 'students') return false;
    return true;
  }, [getNormalizedProfileRole]);

  const isStudentProfile = useCallback((raw = {}) => {
    const normalizedRole = getNormalizedProfileRole(raw);
    return normalizedRole === 'student' || normalizedRole === 'students';
  }, [getNormalizedProfileRole]);

  const isEmployerProfile = useCallback((raw = {}) => {
    const normalizedRole = getNormalizedProfileRole(raw);
    return !!(raw.is_employer || normalizedRole === 'employer');
  }, [getNormalizedProfileRole]);

  // Normalization helper: lowercase, strip dots & ampersands, collapse whitespace
  const normalizeValue = useCallback((val) => {
    return String(val || '')
      .toLowerCase()
      .replace(/[.&]/g, '')
      .replace(/\s+/g, ' ')
      .trim();
  }, []);

  // Base directory rows from secure RPC; attach _raw for admin-only diagnostics
  const base = useMemo(
    () => (secureRows || []).map((row) => ({ ...row, _raw: row })),
    [secureRows]
  );

  // Load aggregated education for current page of profiles so search can
  // match additional degrees as well.
  useEffect(() => {
    const ids = (secureRows || []).map((r) => r.id).filter(Boolean);
    if (!ids.length) {
      setEducationSearchById(new Map());
      return;
    }

    let cancelled = false;
    (async () => {
      try {
        const { data, error } = await supabase
          .from('v_profile_degrees_education')
          .select('profile_id, education')
          .in('profile_id', ids);

        if (error) throw error;

        const map = new Map();
        (data || []).forEach((row) => {
          const parts = [];
          if (Array.isArray(row.education)) {
            row.education.forEach((deg) => {
              if (!deg) return;
              if (deg.degree) parts.push(String(deg.degree));
              if (deg.department) parts.push(String(deg.department));
              if (deg.institution) parts.push(String(deg.institution));
              if (deg.year) parts.push(String(deg.year));
            });
          }
          map.set(row.profile_id, parts.join(' '));
        });

        if (!cancelled) {
          setEducationSearchById(map);
        }
      } catch (e) {
        // Best-effort only; directory should continue to work even if this view
        // is unavailable or partially populated.
        if (!cancelled) {
          setEducationSearchById(new Map());
        }
      }
    })();

    return () => {
      cancelled = true;
    };
  }, [secureRows]);

  const loadRels = useCallback(async () => {
    // Relationship states for all others
    const { data, error } = await supabase
      .from('v_directory_connection_states')
      .select('other_user_id, status, pending_side, edge_ts');
    if (!error) {
      const map = new Map((data || []).map(r => [r.other_user_id, r]));
      setRelMap(map);
      setRelsLoaded(true);
    }
  }, []);

  const loadCounts = useCallback(async () => {
    if (!me?.id) return;
    // Use head:true exact counts to avoid transferring rows
    const [recvRes, sentRes, connRes] = await Promise.all([
      supabase
        .from('connections')
        .select('id', { count: 'exact', head: true })
        .eq('recipient_id', me.id)
        .eq('status', 'pending'),
      supabase
        .from('connections')
        .select('id', { count: 'exact', head: true })
        .eq('requester_id', me.id)
        .eq('status', 'pending'),
      supabase
        .from('connections')
        .select('id', { count: 'exact', head: true })
        .or(`requester_id.eq.${me.id},recipient_id.eq.${me.id}`)
        .eq('status', 'accepted')
    ]);
    setCounts({
      received: recvRes?.count ?? 0,
      sent: sentRes?.count ?? 0,
      connected: connRes?.count ?? 0,
    });
  }, [me?.id]);

  const reloadRelsAndCounts = useCallback(async () => {
    await Promise.all([loadRels(), loadCounts()]);
  }, [loadRels, loadCounts]);

  // Fetch approved mentor IDs from existing `mentors` table (same pattern as legacy AlumniDirectory.js)
  useEffect(() => {
    let cancelled = false;
    (async () => {
      try {
        const { data, error } = await supabase
          .from('mentors')
          .select('user_id')
          .eq('status', 'approved');
        if (!cancelled && !error && Array.isArray(data)) {
          setApprovedMentorIds(new Set(data.map((m) => m.user_id).filter(Boolean)));
        }
      } catch (e) {
        logger.error('Failed to fetch mentor IDs:', e);
      }
    })();
    return () => { cancelled = true; };
  }, []);

  // Load rels and counts once user is known
  useEffect(() => {
    if (!me) return;
    loadRels();
    loadCounts();
  }, [me, loadCounts, loadRels]);

  // Profiles are loaded by hook. Just ensure rels are loaded for tab filters.
  useEffect(() => {
    if (!me) return;
    if (!['alumni', 'students'].includes(activeFilter) && !relsLoaded) return;
    // No-op: hook handles data loading. We keep this effect to honor dependencies without warnings.
  }, [me, debouncedSearch, currentPage, itemsPerPage, activeFilter, filters.batchYears, filters.departments, sortBy, tabIds, relsLoaded]);

  // Realtime: refetch rels + counts on any connections change for me
  useConnectionsRealtime(me?.id, reloadRelsAndCounts);

  // Debounce search input
  useEffect(() => {
    const t = setTimeout(() => setDebouncedSearch(searchTerm), 300);
    return () => clearTimeout(t);
  }, [searchTerm]);

  // Close filter drawer on Escape key and return focus to trigger button
  useEffect(() => {
    if (!showFilters) return;
    const handleKeyDown = (e) => {
      if (e.key === 'Escape') {
        closeFilters();
      }
    };
    document.addEventListener('keydown', handleKeyDown);
    return () => document.removeEventListener('keydown', handleKeyDown);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [showFilters]); // intentionally omitting closeFilters — stable ref

  // Reset pagination when tab changes; also reload profiles
  useEffect(() => {
    setCurrentPage(1);

    // Directory data is paginated server-side across *all* roles. Since role switching is
    // done client-side, the current page may not include student rows even if they exist.
    // When switching to Students, increase the page size (bounded) to include them.
    if (activeFilter === 'students' || (activeFilter === 'employers' && isAdmin)) {
      const SAFE_CAP = 500;
      const desired = Math.min(Math.max(itemsPerPage, maxRoleCount || itemsPerPage), SAFE_CAP);
      if (desired !== itemsPerPage) {
        setItemsPerPage(desired);
      }
    } else {
      if (itemsPerPage !== 24) {
        setItemsPerPage(24);
      }
    }
  }, [activeFilter, itemsPerPage, maxRoleCount, isAdmin]);

  // FC-011 Fix: When client-side filters are active, fetch all rows (bounded)
  // so filters apply to the full dataset, not just the current page.
  const hasActiveClientFilters =
    filters.mentorsOnly ||
    filters.connectionState ||
    (filters.batchYears && filters.batchYears.length > 0) ||
    (filters.locations && filters.locations.length > 0) ||
    (filters.departments && filters.departments.length > 0) ||
    (filters.degrees && filters.degrees.length > 0);

  useEffect(() => {
    const FILTER_SAFE_CAP = 500;
    if (hasActiveClientFilters && itemsPerPage < FILTER_SAFE_CAP) {
      setItemsPerPage(FILTER_SAFE_CAP);
    } else if (!hasActiveClientFilters && activeFilter === 'alumni' && itemsPerPage !== 24) {
      setItemsPerPage(24);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [hasActiveClientFilters]);

  // Handler for the filter panel: update a single filter key
  const handleFilterUpdate = useCallback((key, value) => {
    setFilters((prev) => ({ ...prev, [key]: value }));
    setCurrentPage(1);
  }, []);

  const clearAllFilters = useCallback(() => {
    setFilters({
      mentorsOnly: false,
      batchYears: [],
      locations: [],
      departments: [],
      degrees: [],
      connectionState: '',
    });
    setCurrentPage(1);
  }, []);

  const closeFilters = useCallback(() => {
    setShowFilters(false);
    setTimeout(() => {
      filterButtonRef.current?.focus();
    }, 0);
  }, []);

  // Merge profiles with relationship state
  const withRel = useMemo(
    () => (base || []).map((p) => ({
      ...p,
      // Relationship information from v_directory_connection_states
      rel: relMap.get(p.id) || { status: null, pending_side: null, edge_ts: null },
    })),
    [base, relMap]
  );

  // Priority strip: pending (sent or received), sort by newest edge_ts
  const priority = useMemo(() => {
    return withRel
      .filter(p => p.rel.status === 'pending')
      .sort((a, b) => new Date(b.rel.edge_ts || 0) - new Date(a.rel.edge_ts || 0))
      .slice(0, 8);
  }, [withRel]);

  const topIds = useMemo(() => new Set(priority.map(p => p.id)), [priority]);

  const rest = useMemo(() => withRel.filter(p => !topIds.has(p.id)), [withRel, topIds]);

  const applyFilter = useCallback((list, filter) => {
    if (filter === 'employers') return list.filter(p => isEmployerProfile(p._raw || p));
    if (filter === 'alumni') return list.filter(p => isAlumniProfile(p._raw || p));
    if (filter === 'students') return list.filter(p => isStudentProfile(p._raw || p));
    if (filter === 'received') return list.filter(p => p.rel.status === 'pending' && p.rel.pending_side === 'received');
    if (filter === 'sent') return list.filter(p => p.rel.status === 'pending' && p.rel.pending_side === 'sent');
    if (filter === 'connected') return list.filter(p => p.rel.status === 'accepted');
    return list;
  }, [isAlumniProfile, isEmployerProfile, isStudentProfile]);

  const filtered = useMemo(() => {
    const baseList = activeFilter === 'alumni' ? rest : withRel;
    let list = applyFilter(baseList, activeFilter);

    // RPC already filters to approved/active profiles via directory_profiles_public view;
    // only enforce role visibility here (alumni/student only for non-admin directory)
    if (!isAdmin) {
      list = list.filter((p) => {
        const raw = p._raw || p;
        const r = String(raw.role || '').toLowerCase();
        return r === 'alumni' || r === 'student';
      });
    }

    // Apply free-text search client-side as a safety net across name, company, and location
    const qSearch = normalizeValue(debouncedSearch || '');
    if (qSearch) {
      list = list.filter((p) => {
        const raw = p._raw || p;
        const educationSearch = educationSearchById.get(raw.id) || '';
        const haystack = [
          raw.name,
          raw.full_name,
          raw.first_name,
          raw.last_name,
          raw.degree_program,
          raw.company_name,
          raw.current_job_title,
          raw.current_title,
          raw.job_title,
          raw.location,
          raw.location_city,
          raw.location_country,
          educationSearch,
        ]
          .filter(Boolean)
          .join(' ');
        return normalizeValue(haystack).includes(qSearch);
      });
    }

    // Apply UI filters (checkbox-based: batch years, locations, departments, degrees)
    const qYears = (filters.batchYears || []).map((y) => Number(y)).filter(Boolean);
    const qLocs = (filters.locations || []).map(normalizeValue).filter(Boolean);
    const qDepts = (filters.departments || []).map(normalizeValue).filter(Boolean);
    const qDegrees = (filters.degrees || []).map(normalizeValue).filter(Boolean);

    if (qYears.length || qLocs.length || qDepts.length || qDegrees.length) {
      list = list.filter((p) => {
        const raw = p._raw || p;

        // Batch year: exact match against any selected year
        if (qYears.length) {
          const yearVal = raw.graduation_year ?? raw.batch_year ?? null;
          if (!qYears.includes(Number(yearVal || 0))) return false;
        }

        // Include all degrees/departments from additional education as well
        const eduAggNorm = normalizeValue(educationSearchById.get(raw.id) || '');

        // Department: substring match against any selected department
        if (qDepts.length) {
          const deptVal = normalizeValue(raw.department || raw.degree_department || '');
          const matchesDept = qDepts.some((q) => deptVal.includes(q) || eduAggNorm.includes(q));
          if (!matchesDept) return false;
        }

        // Degree: substring match against any selected degree
        if (qDegrees.length) {
          const degreeVal = normalizeValue(raw.degree_program || raw.degree || '');
          const matchesDegree = qDegrees.some((q) => degreeVal.includes(q) || eduAggNorm.includes(q));
          if (!matchesDegree) return false;
        }

        // Location: substring match against any selected location
        if (qLocs.length) {
          const locVal = normalizeValue([raw.location, raw.location_city, raw.location_country]
            .filter(Boolean)
            .join(' '));
          const matchesLoc = qLocs.some((q) => locVal.includes(q));
          if (!matchesLoc) return false;
        }

        return true;
      });
    }

    // Mentors-only filter: check if profile ID is in the approved mentors set
    if (filters.mentorsOnly) {
      list = list.filter((p) => approvedMentorIds.has(p.id));
    }

    // Connection state filter
    if (filters.connectionState) {
      list = list.filter((p) => {
        const pRel = p.rel || {};
        const pStatus = (pRel.status === 'removed' || pRel.status === 'declined') ? null : pRel.status;
        const pSide = pRel.pending_side;
        if (filters.connectionState === 'connected') {
          return ['accepted', 'connected'].includes(pStatus);
        }
        if (filters.connectionState === 'open') {
          return !pStatus;
        }
        if (filters.connectionState === 'incoming') {
          return pStatus === 'pending' && pSide === 'received';
        }
        if (filters.connectionState === 'sent') {
          return pStatus === 'pending' && pSide === 'sent';
        }
        return true;
      });
    }

    return list;
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [withRel, rest, activeFilter, applyFilter, debouncedSearch, filters.mentorsOnly, filters.batchYears, filters.locations, filters.departments, filters.degrees, filters.connectionState, educationSearchById, normalizeValue, approvedMentorIds]); // intentionally omitting isAdmin

  // The secure RPC already applies pagination and sorting via page/pageSize/sortBy;
  // we only apply client-side filters (batch/department/degree/title/location).
  // Company sort is now server-side (FC-010 fix: RPC supports p_sort_field='company').
  const pageItems = useMemo(() => filtered, [filtered]);
  const hasNextPage = base.length >= itemsPerPage;
  const totalPages = totalCount
    ? Math.max(1, Math.ceil(totalCount / itemsPerPage))
    : null;

  if (role === 'employer') {
    return (
      <div className="mx-auto max-w-[1600px] px-4 py-6">
        <div className="p-6 text-sm text-center" style={{ border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)', background: 'var(--fc-surface)', color: 'var(--fc-text-body)' }}>
          {t('directory.employerAccessDenied')}
        </div>
      </div>
    );
  }

  if (isBlocked) {
    return (
      <div className="flex items-center justify-center min-h-[50vh] px-4">
        <div className="text-center max-w-md">
          <h2 className="text-lg font-semibold text-gray-900 mb-2">{t('directory.accessRestrictedTitle')}</h2>
          <p className="text-sm text-gray-500">{t('directory.accessRestrictedBody')}</p>
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen" style={{ background: 'var(--fc-bg)' }}>
      <ErrorBoundary>
        <div className="mx-auto max-w-[1800px] px-4 sm:px-6 lg:px-8 py-6 space-y-6">
          {/* ====== Page Header (brand style — no gradient hero) ====== */}
          <header data-testid="directory-header" className="pb-5" style={{ borderBottom: '1px solid var(--fc-divider)' }}>
            <div className="flex flex-col gap-4 lg:flex-row lg:items-start lg:justify-between">
              <div className="flex-1">
                <p className="text-[11px] font-semibold uppercase tracking-[0.14em]" style={{ color: 'var(--fc-primary)' }}>
                  {t('directory.alumniNetwork')}
                </p>
                <h1 className="mt-1.5 text-2xl sm:text-3xl font-bold tracking-tight" style={{ color: 'var(--fc-text-heading)' }}>
                  {t('directory.title')}
                </h1>
                <p className="mt-1.5 text-sm max-w-2xl leading-relaxed" style={{ color: 'var(--fc-text-body)' }}>
                  {t('directory.subtitle')}
                </p>
              </div>
              <div className="flex flex-wrap gap-2">
                <button
                  type="button"
                  onClick={() => {
                    if (typeof navigator !== 'undefined' && navigator.share) {
                      navigator.share({ title: t('directory.title'), url: window.location.href }).catch(() => {});
                    } else if (typeof navigator !== 'undefined' && navigator.clipboard) {
                      navigator.clipboard.writeText(window.location.href).catch(() => {});
                    }
                  }}
                  style={{ background: 'var(--fc-surface)', color: 'var(--fc-text-heading)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-button)', boxShadow: 'var(--fc-shadow-card)' }}
                  className="inline-flex items-center gap-2 px-4 py-2.5 text-sm font-semibold transition-all hover:bg-[var(--fc-surface-soft)] active:scale-[0.98]"
                  aria-label={t('directory.shareDirectoryAria')}
                  data-testid="directory-share-btn"
                >
                  <ShareIcon className="h-4 w-4" aria-hidden="true" />
                  {t('directory.shareDirectory')}
                </button>
                <button
                  type="button"
                  onClick={() => navigate('/admin/invites')}
                  style={{ background: 'var(--fc-primary)', color: 'var(--fc-text-on-primary)', borderRadius: 'var(--fc-radius-button)', boxShadow: 'var(--fc-shadow-button)' }}
                  className="inline-flex items-center gap-2 px-4 py-2.5 text-sm font-semibold transition-all active:scale-[0.98]"
                  aria-label={t('directory.inviteAlumniAria')}
                  data-testid="directory-invite-btn"
                >
                  <UserPlusIcon className="h-4 w-4" aria-hidden="true" />
                  {t('directory.inviteAlumni')}
                </button>
              </div>
            </div>
          </header>

          {/* ====== FC-UI-14: Directory / My Connections view switcher ====== */}
          <div className="flex items-center gap-2" role="tablist" aria-label={t('directory.directoryView')}>
            <button
              type="button"
              onClick={() => setDirectoryView('directory')}
              role="tab"
              aria-selected={directoryView === 'directory'}
              data-testid="directory-view-tab"
              style={directoryView === 'directory'
                ? { background: 'var(--fc-primary)', color: 'var(--fc-text-on-primary)', borderRadius: 'var(--fc-radius-button)' }
                : { background: 'var(--fc-surface)', color: 'var(--fc-text-muted)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-button)' }}
              className="inline-flex items-center gap-2 px-4 py-2 text-sm font-semibold transition-all"
            >
              <UsersIcon className="h-4 w-4" aria-hidden="true" />
              {t('directory.tabDirectory')}
            </button>
            <button
              type="button"
              onClick={() => setDirectoryView('connections')}
              role="tab"
              aria-selected={directoryView === 'connections'}
              data-testid="connections-view-tab"
              style={directoryView === 'connections'
                ? { background: 'var(--fc-primary)', color: 'var(--fc-text-on-primary)', borderRadius: 'var(--fc-radius-button)' }
                : { background: 'var(--fc-surface)', color: 'var(--fc-text-muted)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-button)' }}
              className="inline-flex items-center gap-2 px-4 py-2 text-sm font-semibold transition-all"
            >
              <LinkIcon className="h-4 w-4" aria-hidden="true" />
              {t('directory.tabMyConnections')}
              {(counts.received || 0) > 0 && (
                <span style={{ background: directoryView === 'connections' ? 'rgba(255,255,255,0.25)' : 'var(--fc-primary)', color: 'var(--fc-text-on-primary)' }} className="inline-flex h-5 min-w-[20px] items-center justify-center rounded-full px-1.5 text-xs font-bold">
                  {counts.received}
                </span>
              )}
            </button>
            <button
              type="button"
              onClick={() => setDirectoryView('favorites')}
              role="tab"
              aria-selected={directoryView === 'favorites'}
              data-testid="favorites-view-tab"
              style={directoryView === 'favorites'
                ? { background: 'var(--fc-primary)', color: 'var(--fc-text-on-primary)', borderRadius: 'var(--fc-radius-button)' }
                : { background: 'var(--fc-surface)', color: 'var(--fc-text-muted)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-button)' }}
              className="inline-flex items-center gap-2 px-4 py-2 text-sm font-semibold transition-all"
            >
              <BookmarkIcon className="h-4 w-4" aria-hidden="true" />
              {t('directory.tabFavorites')}
              {bookmarks.length > 0 && (
                <span style={{ background: directoryView === 'favorites' ? 'var(--fc-primary-soft)' : 'var(--fc-primary)', color: 'var(--fc-text-on-primary)' }} className="inline-flex h-5 min-w-[20px] items-center justify-center rounded-full px-1.5 text-xs font-bold">
                  {bookmarks.length}
                </span>
              )}
            </button>
          </div>

          {/* ====== My Connections view (FC-UI-14: reuse existing ConnectionsPanel) ====== */}
          {directoryView === 'connections' && (
            <div className="rounded-xl" style={{ background: 'var(--fc-surface)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)' }}>
              <div className="p-4 sm:p-6">
                <ConnectionsPanel currentUserId={me?.id} />
              </div>
            </div>
          )}

          {/* ====== Favorites view (FC-013: bookmarked profiles) ====== */}
          {directoryView === 'favorites' && (
            <div className="space-y-4">
              {bookmarksError && (
                <ErrorState
                  title={t('directory.favoritesLoadErrorTitle')}
                  message={bookmarksError}
                  onRetry={reloadBookmarks}
                />
              )}
              {!bookmarksError && bookmarksLoading && (
                <DirectoryGrid items={[]} meId={me?.id} loading={true} viewMode={viewMode} />
              )}
              {!bookmarksError && !bookmarksLoading && bookmarks.length === 0 && (
                <div
                  data-testid="favorites-empty-state"
                  className="p-12 sm:p-16 text-center shadow-sm"
                  style={{ background: 'var(--fc-surface)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)' }}
                >
                  <div className="mx-auto max-w-md">
                    <div className="mx-auto h-16 w-16 rounded-full flex items-center justify-center mb-4" style={{ background: 'var(--fc-gray-pill)' }}>
                      <BookmarkIcon className="h-8 w-8" style={{ color: 'var(--fc-text-light)' }} aria-hidden="true" />
                    </div>
                    <h3 className="text-lg font-bold mb-2" style={{ color: 'var(--fc-text-heading)' }}>{t('directory.noFavoritesTitle')}</h3>
                    <p className="text-sm mb-4" style={{ color: 'var(--fc-text-muted)' }}>
                      {t('directory.noFavoritesDescription')}
                    </p>
                    <button
                      type="button"
                      onClick={() => setDirectoryView('directory')}
                      className="inline-flex items-center gap-2 px-5 py-2.5 text-sm font-semibold transition-all active:scale-[0.98]"
                      style={{
                        background: 'var(--fc-primary)',
                        color: 'var(--fc-text-on-primary)',
                        borderRadius: 'var(--fc-radius-button)',
                        boxShadow: 'var(--fc-shadow-button)',
                      }}
                      data-testid="favorites-empty-browse-cta"
                    >
                      <UsersIcon className="h-4 w-4" aria-hidden="true" />
                      {t('directory.browseDirectory')}
                    </button>
                  </div>
                </div>
              )}
              {!bookmarksError && !bookmarksLoading && bookmarks.length > 0 && (
                <DirectoryGrid
                  items={bookmarks.map((b) => ({ ...b, id: b.profile_id }))}
                  meId={me?.id}
                  onChanged={reloadBookmarks}
                  viewMode={viewMode}
                />
              )}
            </div>
          )}

          {/* ====== Directory view (default) ====== */}
          {directoryView === 'directory' && (
          <>
          {/* ====== Metric Cards Row (Penpot style — white, no gradient) ====== */}
          <DirectoryMetricCards
            peopleShown={pageItems.length || totalCount || 0}
            connections={counts.connected || 0}
            mentorsAvailable={approvedMentorIds.size || 0}
            pending={(counts.received || 0) + (counts.sent || 0)}
            loading={loading && !pageItems.length}
          />

          {/* ====== Student notice (preserved) ====== */}
          {role === 'student' && (
            <div className="rounded-xl px-4 py-3 text-sm" style={{ border: '1px solid var(--fc-primary-soft)', background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)', borderRadius: 'var(--fc-radius-button)' }}>
              <p className="font-medium">
                {t('directory.studentNoticeTitle')}
              </p>
              <p className="mt-1" style={{ color: 'var(--fc-primary-text)', opacity: 0.85 }}>
                {t('directory.studentNoticeBody')}
              </p>
            </div>
          )}

          {/* ====== Main two-column layout: left filter panel + right results ====== */}
          <div className="flex flex-col gap-6 lg:flex-row">
            {/* Left filter panel — desktop (Penpot checkbox style) */}
            <aside className="hidden w-64 flex-shrink-0 lg:block">
              <div className="sticky top-[68px]">
                <DirectoryFilterPanel
                  filters={filters}
                  onFilterChange={handleFilterUpdate}
                  onClearAll={clearAllFilters}
                  profiles={withRel}
                  mentorCount={approvedMentorIds.size}
                />
              </div>
            </aside>

            {/* Right results column */}
            <section className="min-w-0 flex-1 space-y-4">
              {/* Search input (Penpot style — white rounded-2xl with icon) */}
              <div className="flex flex-col gap-3 lg:flex-row lg:items-center lg:justify-between">
                <div className="relative flex-1">
                  <MagnifyingGlassIcon className="absolute left-3.5 top-1/2 h-5 w-5 -translate-y-1/2" style={{ color: 'var(--fc-text-light)' }} aria-hidden="true" />
                  <input
                    type="search"
                    value={searchTerm}
                    onChange={(e) => {
                      setSearchTerm(e.target.value);
                      setCurrentPage(1);
                    }}
                    placeholder={t('directory.searchByPlaceholder')}
                    aria-label={t('directory.searchAria')}
                    data-testid="directory-search-input"
                    style={{
                      background: 'var(--fc-surface)',
                      border: '1px solid var(--fc-border)',
                      borderRadius: 'var(--fc-radius-input)',
                      color: 'var(--fc-text-heading)',
                      boxShadow: 'var(--fc-shadow-card)',
                    }}
                    onFocus={(e) => { e.target.style.borderColor = 'var(--fc-primary)'; e.target.style.boxShadow = '0 0 0 3px rgba(65, 101, 225, 0.12)'; }}
                    onBlur={(e) => { e.target.style.borderColor = 'var(--fc-border)'; e.target.style.boxShadow = 'var(--fc-shadow-card)'; }}
                    className="w-full py-2.5 pl-11 pr-10 text-sm transition-all focus:outline-none"
                  />
                  {searchTerm && (
                    <button
                      type="button"
                      onClick={() => setSearchTerm('')}
                      style={{ background: 'var(--fc-gray-pill)', color: 'var(--fc-text-muted)' }}
                      className="absolute right-3 top-1/2 flex h-6 w-6 -translate-y-1/2 items-center justify-center rounded-full transition-colors"
                      aria-label={t('jobs.clearSearch')}
                    >
                      <XMarkIcon className="h-4 w-4" aria-hidden="true" />
                    </button>
                  )}
                </div>
                {/* Mobile filter button */}
                <button
                  ref={filterButtonRef}
                  type="button"
                  onClick={() => setShowFilters(true)}
                  style={{
                    background: 'var(--fc-surface)',
                    border: '1px solid var(--fc-border)',
                    borderRadius: 'var(--fc-radius-button)',
                    color: 'var(--fc-text-body)',
                    boxShadow: 'var(--fc-shadow-card)',
                  }}
                  className="lg:hidden inline-flex items-center justify-center gap-2 px-4 py-2.5 text-sm font-medium transition-colors"
                  aria-label={t('directory.openFilters')}
                >
                  <FunnelIcon className="h-5 w-5" style={{ color: 'var(--fc-text-muted)' }} aria-hidden="true" />
                  <span>{t('jobs.filters')}</span>
                  {(filters.mentorsOnly || filters.connectionState || (filters.batchYears && filters.batchYears.length) || (filters.locations && filters.locations.length) || (filters.departments && filters.departments.length) || (filters.degrees && filters.degrees.length)) && (
                    <span style={{ background: 'var(--fc-primary)', color: 'var(--fc-text-on-primary)' }} className="ml-1 inline-flex h-5 min-w-[20px] items-center justify-center rounded-full px-1.5 text-xs font-bold">
                      {(filters.batchYears || []).length + (filters.locations || []).length + (filters.departments || []).length + (filters.degrees || []).length + (filters.mentorsOnly ? 1 : 0) + (filters.connectionState ? 1 : 0)}
                    </span>
                  )}
                </button>
              </div>

              {/* Count + Grid/List toggle + Sort dropdown (brand style) */}
              <div className="flex flex-wrap items-center justify-between gap-3">
                <p className="text-sm" style={{ color: 'var(--fc-text-body)' }} aria-live="polite" data-testid="directory-result-count">
                  {t('directory.resultCount', { count: pageItems.length })}
                </p>
                <div className="flex flex-wrap items-center gap-2">
                  {/* Grid/List toggle as a segmented control */}
                  <div className="inline-flex p-0.5" style={{ border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-button)', background: 'var(--fc-surface)' }} role="group" aria-label={t('directory.viewMode')}>
                    <button
                      type="button"
                      onClick={() => setViewMode('grid')}
                      aria-label={t('jobs.gridView')}
                      aria-pressed={viewMode === 'grid'}
                      data-testid="view-mode-grid"
                      style={viewMode === 'grid'
                        ? { background: 'var(--fc-primary)', color: 'var(--fc-text-on-primary)', borderRadius: '16px' }
                        : { color: 'var(--fc-text-muted)' }}
                      className="px-3 py-1.5 text-xs font-semibold transition-all"
                    >
                      {t('directory.grid')}
                    </button>
                    <button
                      type="button"
                      onClick={() => setViewMode('list')}
                      aria-label={t('jobs.listView')}
                      aria-pressed={viewMode === 'list'}
                      data-testid="view-mode-list"
                      style={viewMode === 'list'
                        ? { background: 'var(--fc-primary)', color: 'var(--fc-text-on-primary)', borderRadius: '16px' }
                        : { color: 'var(--fc-text-muted)' }}
                      className="px-3 py-1.5 text-xs font-semibold transition-all"
                    >
                      {t('directory.list')}
                    </button>
                  </div>
                  <select
                    data-testid="directory-sort-dropdown"
                    value={sortBy}
                    onChange={(e) => { setSortBy(e.target.value); setCurrentPage(1); }}
                    aria-label={t('directory.sortBy')}
                    style={{
                      background: 'var(--fc-surface)',
                      border: '1px solid var(--fc-border)',
                      borderRadius: 'var(--fc-radius-button)',
                      color: 'var(--fc-text-heading)',
                      boxShadow: 'var(--fc-shadow-card)',
                    }}
                    onFocus={(e) => { e.target.style.borderColor = 'var(--fc-primary)'; }}
                    onBlur={(e) => { e.target.style.borderColor = 'var(--fc-border)'; }}
                    className="px-3 py-2 text-sm font-medium transition-all focus:outline-none cursor-pointer"
                  >
                    <option value="full_name,asc">{t('directory.sortNameAsc')}</option>
                    <option value="full_name,desc">{t('directory.sortNameDesc')}</option>
                    <option value="graduation_year,desc">{t('directory.sortGraduationNewest')}</option>
                    <option value="graduation_year,asc">{t('directory.sortGraduationOldest')}</option>
                    <option value="company,asc">{t('profile.company')}</option>
                  </select>
                </div>
              </div>

              {/* Active filter chips (brand style — unified pill system) */}
              {(filters.mentorsOnly || filters.connectionState || (filters.batchYears && filters.batchYears.length) || (filters.locations && filters.locations.length) || (filters.departments && filters.departments.length) || (filters.degrees && filters.degrees.length)) && (
                <div className="flex flex-wrap items-center gap-2" data-testid="active-filter-chips">
                  <span className="text-xs font-medium" style={{ color: 'var(--fc-text-muted)' }}>{t('directory.activeFilters')}</span>
                  {filters.mentorsOnly && (
                    <span style={{ background: 'var(--fc-lavender-bg)', color: 'var(--fc-primary-text)' }} className="flex items-center gap-1.5 rounded-full pl-3 pr-1.5 py-1.5 text-xs font-semibold">
                      {t('directory.mentorsOnlyChip')}
                      <button type="button" onClick={() => handleFilterUpdate('mentorsOnly', false)} className="ml-0.5 rounded-full p-0.5 transition-colors" aria-label={t('directory.removeMentorsOnlyFilter')}>
                        <XMarkIcon className="h-3.5 w-3.5" aria-hidden="true" />
                      </button>
                    </span>
                  )}
                  {(filters.batchYears || []).map((y) => (
                    <span key={`batch-${y}`} style={{ background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)' }} className="flex items-center gap-1.5 rounded-full pl-3 pr-1.5 py-1.5 text-xs font-semibold">
                      {t('directory.batchChip', { year: y })}
                      <button type="button" onClick={() => handleFilterUpdate('batchYears', (filters.batchYears || []).filter((v) => v !== y))} className="ml-0.5 rounded-full p-0.5 transition-colors" aria-label={t('directory.removeBatchFilter', { year: y })}>
                        <XMarkIcon className="h-3.5 w-3.5" aria-hidden="true" />
                      </button>
                    </span>
                  ))}
                  {(filters.locations || []).map((l) => (
                    <span key={`loc-${l}`} style={{ background: 'var(--fc-gray-pill)', color: 'var(--fc-text-muted)' }} className="flex items-center gap-1.5 rounded-full pl-3 pr-1.5 py-1.5 text-xs font-semibold">
                      {l}
                      <button type="button" onClick={() => handleFilterUpdate('locations', (filters.locations || []).filter((v) => v !== l))} className="ml-0.5 rounded-full p-0.5 transition-colors" aria-label={t('directory.removeFilter', { value: l })}>
                        <XMarkIcon className="h-3.5 w-3.5" aria-hidden="true" />
                      </button>
                    </span>
                  ))}
                  {(filters.departments || []).map((d) => (
                    <span key={`dept-${d}`} style={{ background: 'var(--fc-gray-pill)', color: 'var(--fc-text-muted)' }} className="flex items-center gap-1.5 rounded-full pl-3 pr-1.5 py-1.5 text-xs font-semibold">
                      {d}
                      <button type="button" onClick={() => handleFilterUpdate('departments', (filters.departments || []).filter((v) => v !== d))} className="ml-0.5 rounded-full p-0.5 transition-colors" aria-label={t('directory.removeFilter', { value: d })}>
                        <XMarkIcon className="h-3.5 w-3.5" aria-hidden="true" />
                      </button>
                    </span>
                  ))}
                  {(filters.degrees || []).map((dg) => (
                    <span key={`deg-${dg}`} style={{ background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)' }} className="flex items-center gap-1.5 rounded-full pl-3 pr-1.5 py-1.5 text-xs font-semibold">
                      {dg}
                      <button type="button" onClick={() => handleFilterUpdate('degrees', (filters.degrees || []).filter((v) => v !== dg))} className="ml-0.5 rounded-full p-0.5 transition-colors" aria-label={t('directory.removeFilter', { value: dg })}>
                        <XMarkIcon className="h-3.5 w-3.5" aria-hidden="true" />
                      </button>
                    </span>
                  ))}
                  {filters.connectionState && (
                    <span style={{ background: 'var(--fc-lavender-bg)', color: 'var(--fc-primary-text)' }} className="flex items-center gap-1.5 rounded-full pl-3 pr-1.5 py-1.5 text-xs font-semibold">
                      {connectionStateLabels[filters.connectionState]}
                      <button type="button" onClick={() => handleFilterUpdate('connectionState', '')} className="ml-0.5 rounded-full p-0.5 transition-colors" aria-label={t('directory.removeFilter', { value: connectionStateLabels[filters.connectionState] })}>
                        <XMarkIcon className="h-3.5 w-3.5" aria-hidden="true" />
                      </button>
                    </span>
                  )}
                  <button
                    type="button"
                    onClick={clearAllFilters}
                    style={{ color: 'var(--fc-primary)' }}
                    className="text-xs font-semibold underline-offset-2 hover:underline"
                    aria-label={t('jobs.clearAllFilters')}
                  >
                    {t('directory.clearAll')}
                  </button>
                </div>
              )}

              {/* Error state */}
              {dirError && !loading && (
                <div data-testid="directory-error-state">
                  <ErrorState
                    title={t('directory.errorTitle')}
                    description={t('directory.errorDescription')}
                    error={dirError}
                    onRetry={refreshDirectory}
                  />
                </div>
              )}

              {/* Partial results banner */}
              {!loading && !dirError && pageItems.length > 0 && (debouncedSearch || filters.mentorsOnly || filters.connectionState || (filters.batchYears && filters.batchYears.length) || (filters.locations && filters.locations.length) || (filters.departments && filters.departments.length) || (filters.degrees && filters.degrees.length)) && (
                <PartialResultsBanner
                  count={pageItems.length}
                  totalCount={totalCount}
                  filterDescription={[
                    debouncedSearch && t('directory.filterDescriptionSearch', { term: debouncedSearch }),
                    filters.mentorsOnly && t('directory.filterDescriptionMentors'),
                    (filters.batchYears && filters.batchYears.length) && t('directory.filterDescriptionBatch', { years: filters.batchYears.join(', ') }),
                    (filters.departments && filters.departments.length) && t('directory.filterDescriptionDepartment', { departments: filters.departments.join(', ') }),
                    (filters.degrees && filters.degrees.length) && t('directory.filterDescriptionDegree', { degrees: filters.degrees.join(', ') }),
                    (filters.locations && filters.locations.length) && t('directory.filterDescriptionLocation', { locations: filters.locations.join(', ') }),
                  ].filter(Boolean).join(', ')}
                  onClearFilters={() => {
                    setSearchTerm('');
                    clearAllFilters();
                  }}
                  className="mb-4"
                />
              )}

              {/* Directory grid/list (Penpot premium cards) */}
              {!loading && !dirError && pageItems.length === 0 ? (
                <div className="p-12 sm:p-16 text-center" style={{ border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)', background: 'var(--fc-surface)', boxShadow: 'var(--fc-shadow-card)' }} role="status" data-testid="directory-empty-state">
                  <div className="mx-auto max-w-md">
                    <div className="mx-auto h-16 w-16 rounded-full flex items-center justify-center mb-4" style={{ background: 'var(--fc-gray-pill)' }}>
                      <svg className="h-8 w-8" style={{ color: 'var(--fc-text-light)' }} fill="none" viewBox="0 0 24 24" stroke="currentColor" aria-hidden="true">
                        <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M17 20h5v-2a3 3 0 00-5.356-1.857M17 20H7m10 0v-2c0-.656-.126-1.283-.356-1.857M7 20H2v-2a3 3 0 015.356-1.857M7 20v-2c0-.656.126-1.283.356-1.857m0 0a5.002 5.002 0 019.288 0M15 7a3 3 0 11-6 0 3 3 0 016 0zm6 3a2 2 0 11-4 0 2 2 0 014 0zM7 10a2 2 0 11-4 0 2 2 0 014 0z" />
                      </svg>
                    </div>
                    <h3 className="text-lg font-bold mb-2" style={{ color: 'var(--fc-text-heading)' }}>{t('directory.noMembersTitle')}</h3>
                    <p className="text-sm" style={{ color: 'var(--fc-text-body)' }}>
                      {isAdmin
                        ? t('directory.noMembersAdmin')
                        : role === 'student'
                          ? t('directory.noMembersStudent')
                          : t('directory.noMembersAlumni')}
                    </p>
                    {(debouncedSearch || filters.mentorsOnly || filters.connectionState || (filters.batchYears && filters.batchYears.length) || (filters.locations && filters.locations.length) || (filters.departments && filters.departments.length) || (filters.degrees && filters.degrees.length)) && (
                      <button
                        type="button"
                        onClick={() => { setSearchTerm(''); clearAllFilters(); }}
                        style={{
                          background: 'var(--fc-primary)',
                          color: 'var(--fc-text-on-primary)',
                          borderRadius: 'var(--fc-radius-button)',
                          boxShadow: 'var(--fc-shadow-button)',
                        }}
                        className="mt-4 inline-flex items-center justify-center px-5 py-2.5 text-sm font-semibold transition-all active:scale-[0.98]"
                      >
                        {t('jobs.clearAllFilters')}
                      </button>
                    )}
                  </div>
                </div>
              ) : !dirError && (
                <DirectoryGrid items={pageItems} meId={me?.id} currentTab={activeFilter} onChanged={reloadRelsAndCounts} loading={loading} viewMode={viewMode} />
              )}

              {/* Pagination */}
              {pageItems.length > 0 && (
                <div className="flex items-center justify-between pt-5" style={{ borderTop: '1px solid var(--fc-divider)' }} data-testid="directory-pagination">
                  <button
                    type="button"
                    data-testid="pagination-prev"
                    style={{
                      background: 'var(--fc-surface)',
                      border: '1px solid var(--fc-border)',
                      borderRadius: 'var(--fc-radius-button)',
                      color: 'var(--fc-text-heading)',
                      boxShadow: 'var(--fc-shadow-card)',
                    }}
                    className="inline-flex items-center gap-1.5 px-4 py-2 text-sm font-semibold transition-all disabled:opacity-40 disabled:cursor-not-allowed"
                    onClick={() => setCurrentPage(p => Math.max(1, p - 1))}
                    disabled={currentPage === 1}
                    aria-label={t('jobs.previousPage')}
                  >
                    <svg className="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" aria-hidden="true"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M15 19l-7-7 7-7" /></svg>
                    {t('common.previous')}
                  </button>
                  <div className="text-sm font-medium" style={{ color: 'var(--fc-text-body)' }} data-testid="pagination-page-info">
                    {t('directory.page')} <span className="text-base font-bold" style={{ color: 'var(--fc-primary)' }}>{currentPage}</span>
                    {totalPages && <span className="ml-1 text-sm" style={{ color: 'var(--fc-text-muted)' }}>{t('directory.pageOf', { total: totalPages })}</span>}
                  </div>
                  <button
                    type="button"
                    data-testid="pagination-next"
                    style={{
                      background: 'var(--fc-surface)',
                      border: '1px solid var(--fc-border)',
                      borderRadius: 'var(--fc-radius-button)',
                      color: 'var(--fc-text-heading)',
                      boxShadow: 'var(--fc-shadow-card)',
                    }}
                    className="inline-flex items-center gap-1.5 px-4 py-2 text-sm font-semibold transition-all disabled:opacity-40 disabled:cursor-not-allowed"
                    onClick={() => setCurrentPage(p => p + 1)}
                    disabled={!hasNextPage}
                    aria-label={t('jobs.nextPage')}
                  >
                    {t('common.next')}
                    <svg className="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" aria-hidden="true"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M9 5l7 7-7 7" /></svg>
                  </button>
                </div>
              )}
            </section>
          </div>

          {/* ====== Mobile/tablet filter drawer (brand style) ====== */}
          {showFilters && (
            <>
              <div className="fixed inset-0 backdrop-blur-sm z-40 lg:hidden" style={{ background: 'rgba(15, 23, 42, 0.25)' }} onClick={closeFilters} aria-hidden="true" />
              <div
                className="fixed right-0 top-0 h-full w-80 max-w-[85%] z-50 lg:hidden flex flex-col"
                style={{ background: 'var(--fc-surface)', boxShadow: 'var(--fc-shadow-elevated)' }}
                role="dialog"
                aria-modal="true"
                aria-label={t('directory.filterOptions')}
              >
                <div className="flex items-center justify-between px-4 py-3" style={{ borderBottom: '1px solid var(--fc-divider)' }}>
                  <h2 className="text-sm font-semibold" style={{ color: 'var(--fc-text-heading)' }}>{t('jobs.filters')}</h2>
                  <button
                    type="button"
                    onClick={closeFilters}
                    style={{ color: 'var(--fc-text-light)' }}
                    className="rounded-full p-2 transition-colors"
                    aria-label={t('directory.closeFilters')}
                  >
                    <XMarkIcon className="h-6 w-6" aria-hidden="true" />
                  </button>
                </div>
                <div className="flex-grow overflow-y-auto">
                  <DirectoryFilterPanel
                    filters={filters}
                    onFilterChange={handleFilterUpdate}
                    onClearAll={clearAllFilters}
                    profiles={withRel}
                    mentorCount={approvedMentorIds.size}
                    className="border-0 rounded-none shadow-none"
                  />
                </div>
                <div className="p-4" style={{ borderTop: '1px solid var(--fc-divider)', background: 'var(--fc-surface-soft)' }}>
                  <button
                    type="button"
                    onClick={closeFilters}
                    data-testid="filter-apply"
                    style={{
                      background: 'var(--fc-primary)',
                      color: 'var(--fc-text-on-primary)',
                      borderRadius: 'var(--fc-radius-button)',
                      boxShadow: 'var(--fc-shadow-button)',
                    }}
                    className="w-full inline-flex items-center justify-center min-h-[44px] px-6 font-semibold transition-all active:scale-[0.98]"
                  >
                    {t('directory.showResults')}
                  </button>
                </div>
              </div>
            </>
          )}
          </>
          )}
        </div>
      </ErrorBoundary>
    </div>
  );
}
