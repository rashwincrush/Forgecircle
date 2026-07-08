import { useState, useEffect, useCallback } from 'react';
import { useSearchParams } from 'react-router-dom';
import { supabase } from '@/lib/supabase';
import { Search, MapPin, Briefcase, GraduationCap, ChevronLeft, ChevronRight } from 'lucide-react';
import { CardSkeleton } from '@/components/Skeletons';
import EmptyState from '@/components/EmptyState';

const PAGE_SIZE = 20;

export default function DirectoryPage() {
  const [searchParams, setSearchParams] = useSearchParams();
  const initialPage = parseInt(searchParams.get('page') || '0', 10);
  const [profiles, setProfiles] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [search, setSearch] = useState('');
  const [yearFilter, setYearFilter] = useState('');
  const [companyFilter, setCompanyFilter] = useState('');
  const [page, setPage] = useState(initialPage);
  const [totalCount, setTotalCount] = useState(0);

  const handlePageChange = useCallback((newPage) => {
    setPage(newPage);
    setSearchParams(newPage === 0 ? {} : { page: String(newPage) });
  }, [setSearchParams]);

  const fetchProfiles = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      let query = supabase
        .from('profiles')
        .select('id, first_name, last_name, full_name, avatar_url, graduation_year, degree, major, current_company, current_position, location, is_mentor', { count: 'exact' })
        .order('full_name', { ascending: true })
        .range(page * PAGE_SIZE, (page + 1) * PAGE_SIZE - 1);

      if (search) {
        query = query.or(`full_name.ilike.%${search}%,first_name.ilike.%${search}%,last_name.ilike.%${search}%`);
      }
      if (yearFilter) {
        query = query.eq('graduation_year', parseInt(yearFilter, 10));
      }
      if (companyFilter) {
        query = query.ilike('current_company', `%${companyFilter}%`);
      }

      const { data, count, err } = await query;
      if (err) throw err;
      setProfiles(data || []);
      setTotalCount(count || 0);
    } catch (e) {
      setError(e.message || 'Failed to load directory');
    } finally {
      setLoading(false);
    }
  }, [search, yearFilter, companyFilter, page]);

  useEffect(() => {
    setPage(0);
    setSearchParams({});
  }, [search, yearFilter, companyFilter, setSearchParams]);

  useEffect(() => {
    const timer = setTimeout(fetchProfiles, 300);
    return () => clearTimeout(timer);
  }, [fetchProfiles]);

  const totalPages = Math.min(Math.ceil(totalCount / PAGE_SIZE), 500);
  const hasNext = page + 1 < totalPages;
  const hasPrev = page > 0;

  return (
    <div>
      <div className="mb-6">
        <h1 className="text-2xl font-bold text-gray-900">Alumni Directory</h1>
        <p className="mt-1 text-sm text-gray-600">Search and connect with fellow alumni</p>
      </div>

      {/* Filters */}
      <div className="mb-6 grid grid-cols-1 gap-4 sm:grid-cols-3">
        <div className="relative">
          <Search className="absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />
          <input
            type="text"
            maxLength={100}
            placeholder="Search by name..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            className="w-full rounded-lg border border-gray-300 py-2 pl-10 pr-3 text-sm focus:border-brand-500 focus:outline-none focus:ring-1 focus:ring-brand-500"
          />
        </div>
        <input
          type="number"
          placeholder="Graduation year"
          value={yearFilter}
          onChange={(e) => setYearFilter(e.target.value)}
          className="rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-brand-500 focus:outline-none focus:ring-1 focus:ring-brand-500"
        />
        <input
          type="text"
          placeholder="Company"
          value={companyFilter}
          onChange={(e) => setCompanyFilter(e.target.value)}
          className="rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-brand-500 focus:outline-none focus:ring-1 focus:ring-brand-500"
        />
      </div>

      {/* Results */}
      {loading ? (
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {Array.from({ length: 6 }).map((_, i) => <CardSkeleton key={i} />)}
        </div>
      ) : error ? (
        <div className="rounded-lg bg-red-50 p-4 text-sm text-red-700">{error}</div>
      ) : profiles.length === 0 ? (
        <EmptyState
          type="directory"
          title="No alumni found"
          message="Try adjusting your search or filters to find alumni."
        />
      ) : (
        <>
          <p className="mb-4 text-sm text-gray-500">
            {totalCount} alumni found — showing {page * PAGE_SIZE + 1}–{Math.min((page + 1) * PAGE_SIZE, totalCount)}
          </p>
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
            {profiles.map((p) => (
              <div
                key={p.id}
                className="rounded-xl border border-gray-200 bg-white p-5 shadow-sm transition hover:shadow-md"
              >
                <div className="flex items-start gap-4">
                  {p.avatar_url ? (
                    <img
                      src={p.avatar_url}
                      alt=""
                      className="h-12 w-12 rounded-full object-cover"
                    />
                  ) : (
                    <div className="flex h-12 w-12 items-center justify-center rounded-full bg-brand-100 text-sm font-semibold text-brand-700">
                      {(p.first_name?.[0] || '?').toUpperCase()}
                    </div>
                  )}
                  <div className="min-w-0 flex-1">
                    <h3 className="truncate font-semibold text-gray-900">
                      {p.full_name || `${p.first_name} ${p.last_name}`}
                    </h3>
                    {p.is_mentor && (
                      <span className="mt-1 inline-block rounded-full bg-green-100 px-2 py-0.5 text-xs font-medium text-green-700">
                        Mentor
                      </span>
                    )}
                  </div>
                </div>
                <div className="mt-4 space-y-2 text-sm text-gray-600">
                  {p.current_position && (
                    <div className="flex items-center gap-2">
                      <Briefcase className="h-4 w-4 text-gray-400" />
                      <span className="truncate">{p.current_position}</span>
                    </div>
                  )}
                  {p.current_company && (
                    <div className="flex items-center gap-2">
                      <Briefcase className="h-4 w-4 text-gray-400" />
                      <span className="truncate">{p.current_company}</span>
                    </div>
                  )}
                  {p.location && (
                    <div className="flex items-center gap-2">
                      <MapPin className="h-4 w-4 text-gray-400" />
                      <span className="truncate">{p.location}</span>
                    </div>
                  )}
                  {p.graduation_year && (
                    <div className="flex items-center gap-2">
                      <GraduationCap className="h-4 w-4 text-gray-400" />
                      <span>Class of {p.graduation_year}</span>
                    </div>
                  )}
                </div>
              </div>
            ))}
          </div>

          {totalPages > 1 && (
            <div className="mt-6 flex items-center justify-center gap-4">
              <button
                onClick={() => handlePageChange(page - 1)}
                disabled={!hasPrev}
                className="flex items-center gap-1 rounded-lg border border-gray-300 px-3 py-2 text-sm font-medium text-gray-600 transition hover:bg-gray-50 disabled:cursor-not-allowed disabled:opacity-40"
              >
                <ChevronLeft className="h-4 w-4" />
                Prev
              </button>
              <span className="text-sm text-gray-500">
                Page {page + 1} of {totalPages}
              </span>
              <button
                onClick={() => handlePageChange(page + 1)}
                disabled={!hasNext}
                className="flex items-center gap-1 rounded-lg border border-gray-300 px-3 py-2 text-sm font-medium text-gray-600 transition hover:bg-gray-50 disabled:cursor-not-allowed disabled:opacity-40"
              >
                Next
                <ChevronRight className="h-4 w-4" />
              </button>
            </div>
          )}
        </>
      )}
    </div>
  );
}
