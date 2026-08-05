/**
 * AdminCompaniesPage — Company CRM list (Company 360 redesign)
 * ForgeRouter V4 Phase 1 / Design System Refresh
 *
 * Frontend-only redesign. Uses existing backend tables + RLS.
 * No schema, RPC, or migration changes.
 */

import React, { useEffect, useState, useMemo, useCallback } from 'react';
import { Link } from 'react-router-dom';
import {
  BuildingOffice2Icon,
  MagnifyingGlassIcon,
  ChevronLeftIcon,
  ChevronRightIcon,
  Squares2X2Icon,
  ListBulletIcon,
  PlusIcon,
  CheckCircleIcon,
  ClockIcon,
  UserGroupIcon,
} from '@heroicons/react/24/outline';
import { fetchCompaniesForCrm, fetchAdminProfiles, updateCompanyCrm } from '../../../api/placementApi';
import { listAdminAndPoProfiles } from '../../../api/admin';
import { useNotification } from '../../../hooks/useNotification';
import { StatusBadge } from './shared';
import { usePermissions } from '../../../hooks/usePermissions';

const PAGE_SIZE = 10;

const SAVED_VIEWS_KEY = 'fc_company_crm_saved_views';

const DEFAULT_VIEWS = [
  { id: 'all', label: 'All Companies', filters: { verification: 'all', relationship: 'all', owner: 'all' } },
  { id: 'pending', label: 'Pending Verification', filters: { verification: 'pending', relationship: 'all', owner: 'all' } },
  { id: 'partners', label: 'Active Partners', filters: { verification: 'all', relationship: 'partner', owner: 'all' } },
  { id: 'unassigned', label: 'Unassigned', filters: { verification: 'all', relationship: 'all', owner: 'unassigned' } },
];

const KANBAN_COLUMNS = [
  { key: 'prospect', label: 'Prospect', color: 'border-blue-400 bg-blue-50' },
  { key: 'partner', label: 'Partner', color: 'border-green-400 bg-green-50' },
  { key: 'inactive', label: 'Inactive', color: 'border-gray-400 bg-gray-50' },
  { key: 'blocked', label: 'Blocked', color: 'border-red-400 bg-red-50' },
];

function CompanyLogo({ company, size = 'h-10 w-10' }) {
  const [imgError, setImgError] = useState(false);
  if (company.logo_url && !imgError) {
    return (
      <img
        src={company.logo_url}
        alt={company.name}
        onError={() => setImgError(true)}
        className={`${size} rounded-lg object-cover border border-gray-200 flex-shrink-0`}
      />
    );
  }
  return (
    <div className={`${size} rounded-lg bg-gradient-to-br from-ocean-100 to-ocean-200 flex items-center justify-center flex-shrink-0 border border-gray-200`}>
      <BuildingOffice2Icon className="h-5 w-5 text-ocean-600" />
    </div>
  );
}

export default function AdminCompaniesPage() {
  const [companies, setCompanies] = useState([]);
  const [owners, setOwners] = useState([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [verificationFilter, setVerificationFilter] = useState('all');
  const [relationshipFilter, setRelationshipFilter] = useState('all');
  const [ownerFilter, setOwnerFilter] = useState('all');
  const [page, setPage] = useState(0);
  const [viewMode, setViewMode] = useState('table');
  const [activeView, setActiveView] = useState('all');
  const [savedViews, setSavedViews] = useState(DEFAULT_VIEWS);
  const [draggedCompany, setDraggedCompany] = useState(null);
  const [dragOverColumn, setDragOverColumn] = useState(null);
  const { showError, showSuccess } = useNotification();

  useEffect(() => {
    const stored = localStorage.getItem(SAVED_VIEWS_KEY);
    if (stored) {
      try {
        setSavedViews([...DEFAULT_VIEWS, ...JSON.parse(stored)]);
      } catch (e) { /* ignore — non-critical, fall back to DEFAULT_VIEWS */ }
    }
  }, []);

  useEffect(() => {
    const load = async () => {
      setLoading(true);
      // P1 fix: Use Promise.allSettled so one failing endpoint doesn't block the entire page
      const [companiesSettled, ownersSettled, poSettled] = await Promise.allSettled([
        fetchCompaniesForCrm(),
        fetchAdminProfiles(),
        // P0 CLS fix: use same admin RPC (email is sensitive under CLS)
        listAdminAndPoProfiles(),
      ]);
      const companiesRes = companiesSettled.status === 'fulfilled' ? companiesSettled.value : { error: companiesSettled.reason };
      const ownersRes = ownersSettled.status === 'fulfilled' ? ownersSettled.value : { error: ownersSettled.reason };
      const placementOfficers = poSettled.status === 'fulfilled' ? poSettled.value : [];
      if (companiesRes.error) {
        showError('Failed to load companies');
      } else {
        setCompanies(companiesRes.data || []);
      }
      const adminOwners = ownersRes.error ? [] : (ownersRes.data || []);
      const poOwners = placementOfficers || [];
      // Merge and dedupe by id (placement officers + admins/platform_owners)
      const mergedOwners = [...adminOwners];
      poOwners.forEach((po) => {
        if (!mergedOwners.some((o) => o.id === po.id)) mergedOwners.push(po);
      });
      mergedOwners.sort((a, b) => (a.full_name || a.email || '').localeCompare(b.full_name || b.email || ''));
      setOwners(mergedOwners);
      setLoading(false);
    };
    load();
  }, [showError]);

  const ownerMap = useMemo(() => {
    const map = {};
    owners.forEach((o) => { map[o.id] = o; });
    return map;
  }, [owners]);

  const filtered = useMemo(() => {
    return companies.filter((c) => {
      const matchesSearch = !search ||
        c.name?.toLowerCase().includes(search.toLowerCase()) ||
        c.industry?.toLowerCase().includes(search.toLowerCase()) ||
        c.location?.toLowerCase().includes(search.toLowerCase());
      const matchesVerification = verificationFilter === 'all' || c.verification_status === verificationFilter;
      const matchesRelationship = relationshipFilter === 'all' || c.relationship_status === relationshipFilter;
      const matchesOwner = ownerFilter === 'all' ||
        (ownerFilter === 'unassigned' && !c.placement_owner_id) ||
        (ownerFilter !== 'unassigned' && c.placement_owner_id === ownerFilter);
      return matchesSearch && matchesVerification && matchesRelationship && matchesOwner;
    });
  }, [companies, search, verificationFilter, relationshipFilter, ownerFilter]);

  const kpiData = useMemo(() => {
    const total = companies.length;
    const verified = companies.filter((c) => c.verification_status === 'verified').length;
    const pending = companies.filter((c) => c.verification_status === 'pending').length;
    const partners = companies.filter((c) => c.relationship_status === 'partner').length;
    return { total, verified, pending, partners };
  }, [companies]);

  const kanbanData = useMemo(() => {
    const groups = {};
    KANBAN_COLUMNS.forEach((col) => { groups[col.key] = []; });
    filtered.forEach((c) => {
      const status = c.relationship_status || 'prospect';
      if (groups[status]) {
        groups[status].push(c);
      } else {
        groups.prospect.push(c);
      }
    });
    return groups;
  }, [filtered]);

  const totalPages = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const currentPage = Math.min(page, totalPages - 1);
  const pageData = filtered.slice(currentPage * PAGE_SIZE, (currentPage + 1) * PAGE_SIZE);

  const resetPage = () => setPage(0);

  const applySavedView = useCallback((view) => {
    setActiveView(view.id);
    setVerificationFilter(view.filters.verification);
    setRelationshipFilter(view.filters.relationship);
    setOwnerFilter(view.filters.owner);
    setSearch('');
    resetPage();
  }, []);

  const isViewActive = (filters) => {
    return filters.verification === verificationFilter &&
      filters.relationship === relationshipFilter &&
      filters.owner === ownerFilter;
  };

  const reloadCompanies = useCallback(async () => {
    const { data, error } = await fetchCompaniesForCrm();
    if (error) {
      showError('Failed to reload companies');
    } else {
      setCompanies(data || []);
    }
  }, [showError]);

  const handleDragStart = useCallback((e, company) => {
    setDraggedCompany(company);
    e.dataTransfer.effectAllowed = 'move';
    e.dataTransfer.setData('text/plain', company.id);
  }, []);

  const handleDragOver = useCallback((e, colKey) => {
    e.preventDefault();
    e.dataTransfer.dropEffect = 'move';
    if (dragOverColumn !== colKey) {
      setDragOverColumn(colKey);
    }
  }, [dragOverColumn]);

  const handleDragLeave = useCallback((e, colKey) => {
    // Only clear if leaving the column entirely (not entering a child)
    if (dragOverColumn === colKey) {
      setDragOverColumn(null);
    }
  }, [dragOverColumn]);

  const handleDrop = useCallback(async (e, colKey) => {
    e.preventDefault();
    setDragOverColumn(null);
    if (!draggedCompany) return;
    const companyId = draggedCompany.id;
    const currentStatus = draggedCompany.relationship_status || 'prospect';
    if (currentStatus === colKey) {
      setDraggedCompany(null);
      return;
    }
    const { error } = await updateCompanyCrm(companyId, { relationship_status: colKey });
    setDraggedCompany(null);
    if (error) {
      showError('Failed to update company status');
    } else {
      showSuccess(`Moved ${draggedCompany.name} to ${colKey}`);
      // Optimistically update local state + reload from server
      setCompanies((prev) =>
        prev.map((c) =>
          c.id === companyId ? { ...c, relationship_status: colKey } : c
        )
      );
      reloadCompanies();
    }
  }, [draggedCompany, showError, showSuccess, reloadCompanies]);

  const handleDragEnd = useCallback(() => {
    setDraggedCompany(null);
    setDragOverColumn(null);
  }, []);

  // P1-3: Keyboard accessibility for kanban — Enter to select, arrows to preview, Enter to commit, Esc to cancel
  const [keyboardPreviewCol, setKeyboardPreviewCol] = useState(null);
  const handleKeyDown = useCallback(async (e, company) => {
    // Enter/Space: toggle selection mode
    if (e.key === 'Enter' || e.key === ' ') {
      e.preventDefault();
      if (draggedCompany?.id === company.id) {
        // Second Enter = commit move
        if (keyboardPreviewCol) {
          const currentStatus = draggedCompany.relationship_status || 'prospect';
          if (keyboardPreviewCol !== currentStatus) {
            const { error } = await updateCompanyCrm(company.id, { relationship_status: keyboardPreviewCol });
            if (error) {
              showError('Failed to update company status');
            } else {
              showSuccess(`Moved ${company.name} to ${keyboardPreviewCol}`);
              setCompanies((prev) =>
                prev.map((c) =>
                  c.id === company.id ? { ...c, relationship_status: keyboardPreviewCol } : c
                )
              );
              reloadCompanies();
            }
          }
          setDraggedCompany(null);
          setKeyboardPreviewCol(null);
        }
      } else {
        // First Enter = select
        setDraggedCompany(company);
        setKeyboardPreviewCol(company.relationship_status || 'prospect');
      }
      return;
    }
    // Escape: cancel selection
    if (e.key === 'Escape' && draggedCompany?.id === company.id) {
      e.preventDefault();
      setDraggedCompany(null);
      setKeyboardPreviewCol(null);
      return;
    }
    if (!draggedCompany || draggedCompany.id !== company.id) return;
    // Arrow keys: preview move (no save yet)
    const colIdx = KANBAN_COLUMNS.findIndex((c) => c.key === keyboardPreviewCol);
    let newIdx = colIdx;
    if (e.key === 'ArrowRight') newIdx = (colIdx + 1) % KANBAN_COLUMNS.length;
    else if (e.key === 'ArrowLeft') newIdx = (colIdx - 1 + KANBAN_COLUMNS.length) % KANBAN_COLUMNS.length;
    else return;
    e.preventDefault();
    setKeyboardPreviewCol(KANBAN_COLUMNS[newIdx].key);
  }, [draggedCompany, keyboardPreviewCol, showError, showSuccess, reloadCompanies]);

  // RCA-A1 fix: Placement components must check isPlacementStaff, NOT isAdminLike.
  // Placement officers are NOT admins — they lack isAdminLike. Using isAdminLike
  // here would block placement officers from their own pages.
  const { isPlacementStaff } = usePermissions();
  if (!isPlacementStaff) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  return (
    <div className="container mx-auto p-4 space-y-4">
      {/* Header */}
      <div className="flex justify-between items-center">
        <h1 className="text-2xl font-bold text-gray-900">Company CRM</h1>
        <Link
          to="/placement-staff/companies/new"
          data-testid="company-create-button"
          className="inline-flex items-center gap-1.5 px-4 py-2 min-h-[44px] border border-transparent rounded-lg shadow-sm text-sm font-medium text-white bg-gradient-to-b from-ocean-500 to-ocean-600 hover:from-ocean-600 hover:to-ocean-700 transition-all"
        >
          <PlusIcon className="h-4 w-4" />
          Create Company
        </Link>
      </div>

      {/* KPI Strip */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-3">
        <div className="bg-white rounded-lg border border-gray-100 p-3 shadow-sm">
          <div className="flex items-center gap-2">
            <BuildingOffice2Icon className="h-5 w-5 text-gray-400" />
            <div>
              <p className="text-xs font-medium text-gray-500 uppercase">Total</p>
              <p className="text-xl font-bold text-gray-900">{kpiData.total}</p>
            </div>
          </div>
        </div>
        <div className="bg-white rounded-lg border border-gray-100 p-3 shadow-sm">
          <div className="flex items-center gap-2">
            <CheckCircleIcon className="h-5 w-5 text-green-500" />
            <div>
              <p className="text-xs font-medium text-gray-500 uppercase">Verified</p>
              <p className="text-xl font-bold text-gray-900">{kpiData.verified}</p>
            </div>
          </div>
        </div>
        <div className="bg-white rounded-lg border border-gray-100 p-3 shadow-sm">
          <div className="flex items-center gap-2">
            <ClockIcon className="h-5 w-5 text-slate-500" />
            <div>
              <p className="text-xs font-medium text-gray-500 uppercase">Pending</p>
              <p className="text-xl font-bold text-gray-900">{kpiData.pending}</p>
            </div>
          </div>
        </div>
        <div className="bg-white rounded-lg border border-gray-100 p-3 shadow-sm">
          <div className="flex items-center gap-2">
            <UserGroupIcon className="h-5 w-5 text-ocean-500" />
            <div>
              <p className="text-xs font-medium text-gray-500 uppercase">Partners</p>
              <p className="text-xl font-bold text-gray-900">{kpiData.partners}</p>
            </div>
          </div>
        </div>
      </div>

      {/* Saved Views */}
      <div className="flex flex-wrap gap-2">
        {savedViews.map((view) => {
          const isActive = view.id === activeView || (view.id !== 'all' && isViewActive(view.filters));
          return (
            <button
              key={view.id}
              onClick={() => applySavedView(view)}
              className={`px-3 py-1.5 min-h-[36px] rounded-lg text-sm font-medium transition-all ${
                isActive
                  ? 'bg-ocean-600 text-white shadow-sm'
                  : 'bg-white text-gray-600 border border-gray-200 hover:bg-gray-50'
              }`}
            >
              {view.label}
            </button>
          );
        })}
      </div>

      {/* Search & Filters */}
      <div className="flex flex-col lg:flex-row gap-3">
        <div className="relative flex-1">
          <MagnifyingGlassIcon className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-gray-400" />
          <input
            type="text"
            placeholder="Search by name, industry, or location..."
            value={search}
            onChange={(e) => { setSearch(e.target.value); resetPage(); setActiveView('all'); }}
            className="w-full pl-10 pr-4 py-2 min-h-[44px] rounded-lg border border-gray-300 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
            aria-label="Search companies"
          />
        </div>
        <select
          value={verificationFilter}
          onChange={(e) => { setVerificationFilter(e.target.value); resetPage(); setActiveView('all'); }}
          className="px-3 py-2 min-h-[44px] rounded-lg border border-gray-300 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
          aria-label="Filter by verification status"
        >
          <option value="all">All Verifications</option>
          <option value="pending">Pending</option>
          <option value="verified">Verified</option>
          <option value="rejected">Rejected</option>
        </select>
        <select
          value={relationshipFilter}
          onChange={(e) => { setRelationshipFilter(e.target.value); resetPage(); setActiveView('all'); }}
          className="px-3 py-2 min-h-[44px] rounded-lg border border-gray-300 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
          aria-label="Filter by relationship status"
        >
          <option value="all">All Relationships</option>
          <option value="prospect">Prospect</option>
          <option value="partner">Partner</option>
          <option value="inactive">Inactive</option>
          <option value="blocked">Blocked</option>
        </select>
        <select
          value={ownerFilter}
          onChange={(e) => { setOwnerFilter(e.target.value); resetPage(); setActiveView('all'); }}
          className="px-3 py-2 min-h-[44px] rounded-lg border border-gray-300 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
          aria-label="Filter by placement owner"
        >
          <option value="all">All Owners</option>
          <option value="unassigned">Unassigned</option>
          {owners.map((o) => (
            <option key={o.id} value={o.id}>{o.full_name || o.email}</option>
          ))}
        </select>
        {/* View toggle */}
        <div className="inline-flex rounded-lg border border-gray-300 overflow-hidden">
          <button
            onClick={() => setViewMode('table')}
            className={`px-3 py-2 min-h-[44px] text-sm font-medium transition-colors ${
              viewMode === 'table' ? 'bg-ocean-600 text-white' : 'bg-white text-gray-600 hover:bg-gray-50'
            }`}
            aria-label="Table view"
          >
            <ListBulletIcon className="h-4 w-4" />
          </button>
          <button
            onClick={() => setViewMode('kanban')}
            className={`px-3 py-2 min-h-[44px] text-sm font-medium transition-colors ${
              viewMode === 'kanban' ? 'bg-ocean-600 text-white' : 'bg-white text-gray-600 hover:bg-gray-50'
            }`}
            aria-label="Kanban view"
          >
            <Squares2X2Icon className="h-4 w-4" />
          </button>
        </div>
      </div>

      {loading ? (
        /* P1-7: Loading skeleton instead of generic spinner */
        <div className="space-y-3" data-testid="company-list-skeleton" role="status" aria-live="polite">
          {[...Array(5)].map((_, i) => (
            <div key={i} className="bg-white rounded-lg border border-gray-100 p-4 shadow-sm animate-pulse">
              <div className="flex items-center gap-3">
                <div className="h-10 w-10 rounded-lg bg-gray-200" />
                <div className="flex-1 space-y-2">
                  <div className="h-4 bg-gray-200 rounded w-1/3" />
                  <div className="h-3 bg-gray-200 rounded w-1/4" />
                </div>
                <div className="h-6 w-20 bg-gray-200 rounded-full" />
              </div>
            </div>
          ))}
        </div>
      ) : filtered.length === 0 ? (
        <div className="bg-white rounded-lg shadow p-8 text-center">
          <BuildingOffice2Icon className="h-12 w-12 text-gray-300 mx-auto mb-3" />
          <h3 className="text-sm font-medium text-gray-900">No companies found</h3>
          <p className="text-sm text-gray-500 mt-1">Try adjusting your filters or create a new company.</p>
          <Link
            to="/placement-staff/companies/new"
            className="inline-flex items-center gap-1 mt-4 px-4 py-2 rounded-lg text-sm font-medium text-white bg-ocean-600 hover:bg-ocean-700"
          >
            <PlusIcon className="h-4 w-4" />
            Create Company
          </Link>
        </div>
      ) : viewMode === 'kanban' ? (
        /* Kanban View */
        <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-4 gap-4">
          {KANBAN_COLUMNS.map((col) => {
            const items = kanbanData[col.key] || [];
            const isDragOver = dragOverColumn === col.key;
            return (
              <div
                key={col.key}
                data-testid={`kanban-column-${col.key}`}
                onDragOver={(e) => handleDragOver(e, col.key)}
                onDragLeave={(e) => handleDragLeave(e, col.key)}
                onDrop={(e) => handleDrop(e, col.key)}
                className={`rounded-lg border-t-4 ${col.color} bg-white shadow-sm transition-all ${
                  isDragOver ? 'border-2 border-dashed border-ocean-400 ring-2 ring-ocean-100' : ''
                }`}
              >
                <div className="px-4 py-3 border-b border-gray-100">
                  <div className="flex items-center justify-between">
                    <h3 className="text-sm font-semibold text-gray-700">{col.label}</h3>
                    <span className="text-xs font-medium text-gray-500 bg-gray-100 px-2 py-0.5 rounded-full">
                      {items.length}
                    </span>
                  </div>
                </div>
                <div className="p-3 space-y-2 max-h-[600px] overflow-y-auto">
                  {items.length === 0 ? (
                    <div className="text-center py-4">
                      <p className="text-xs text-gray-400">No companies</p>
                      <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                        Add a company or drag one in from another column.
                      </div>
                    </div>
                  ) : (
                    items.map((company) => (
                      <div
                        key={company.id}
                        data-testid={`company-card-${company.id}`}
                        draggable
                        onDragStart={(e) => handleDragStart(e, company)}
                        onDragEnd={handleDragEnd}
                        onKeyDown={(e) => handleKeyDown(e, company)}
                        tabIndex={0}
                        role="button"
                        aria-label={`${company.name} — ${col.label}. Press Enter to select, arrow keys to preview move, Enter to commit, Escape to cancel.`}
                        aria-pressed={draggedCompany?.id === company.id}
                        className={`block bg-white rounded-lg border border-gray-200 p-3 hover:shadow-md hover:border-ocean-300 transition-all cursor-grab active:cursor-grabbing focus:outline-none focus:ring-2 focus:ring-ocean-400 ${
                          draggedCompany?.id === company.id ? 'opacity-50 ring-2 ring-ocean-400' : ''
                        }`}
                      >
                        <Link
                          to={`/placement-staff/companies/${company.id}`}
                          onClick={(e) => e.preventDefault()}
                          className="block"
                        >
                          <div className="flex items-start gap-2">
                            <CompanyLogo company={company} size="h-8 w-8" />
                            <div className="min-w-0 flex-1">
                              <p className="text-sm font-medium text-gray-900 truncate">{company.name}</p>
                              <p className="text-xs text-gray-500 truncate">{company.industry || 'No industry'}</p>
                              <div className="flex items-center gap-1.5 mt-1.5">
                                <StatusBadge status={company.verification_status || 'pending'} />
                              </div>
                            </div>
                          </div>
                        </Link>
                      </div>
                    ))
                  )}
                </div>
              </div>
            );
          })}
        </div>
      ) : (
        /* Table View */
        <>
          <div className="bg-white rounded-lg shadow overflow-hidden">
            <div className="overflow-x-auto">
              <table className="min-w-full divide-y divide-gray-200">
                <thead className="bg-gray-50">
                  <tr>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Company</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Industry</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Location</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Verification</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Relationship</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Owner</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">Actions</th>
                  </tr>
                </thead>
                <tbody className="bg-white divide-y divide-gray-200">
                  {pageData.map((company) => {
                    const owner = company.placement_owner_id ? ownerMap[company.placement_owner_id] : null;
                    return (
                      <tr key={company.id} className="hover:bg-gray-50 transition-colors">
                        <td className="px-6 py-4 whitespace-nowrap">
                          <div className="flex items-center gap-3">
                            <CompanyLogo company={company} />
                            <div className="min-w-0">
                              <Link to={`/placement-staff/companies/${company.id}`} className="text-sm font-medium text-gray-900 hover:text-ocean-600">
                                {company.name}
                              </Link>
                              {company.website && (
                                <a href={company.website} target="_blank" rel="noopener noreferrer" className="block text-xs text-ocean-600 hover:text-ocean-700 hover:underline">
                                  {company.website}
                                </a>
                              )}
                            </div>
                          </div>
                        </td>
                        <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{company.industry || '—'}</td>
                        <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{company.location || '—'}</td>
                        <td className="px-6 py-4 whitespace-nowrap">
                          <StatusBadge status={company.verification_status || 'pending'} />
                        </td>
                        <td className="px-6 py-4 whitespace-nowrap">
                          <StatusBadge status={company.relationship_status || 'prospect'} />
                        </td>
                        <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                          {owner ? (
                            <span className="text-gray-700">{owner.full_name || owner.email}</span>
                          ) : (
                            <span className="text-gray-400 italic">Unassigned</span>
                          )}
                        </td>
                        <td className="px-6 py-4 whitespace-nowrap text-sm font-medium">
                          <Link to={`/placement-staff/companies/${company.id}`} className="text-ocean-600 hover:text-ocean-900 mr-4">View</Link>
                          <Link to={`/placement-staff/companies/${company.id}/edit`} className="text-ocean-600 hover:text-ocean-900">Edit</Link>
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
            <div className="flex items-center justify-between">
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
