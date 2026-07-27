import React, { useState, useEffect, useRef } from 'react';
import { Link } from 'react-router-dom';
import { MagnifyingGlassIcon } from '@heroicons/react/24/outline';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';

export default function GlobalSearch() {
  const [query, setQuery] = useState('');
  const [results, setResults] = useState({ companies: [], drives: [], applicants: [] });
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);
  const [showDropdown, setShowDropdown] = useState(false);
  const containerRef = useRef(null);
  const debounceRef = useRef(null);

  useEffect(() => {
    const handler = (e) => {
      if (containerRef.current && !containerRef.current.contains(e.target)) {
        setShowDropdown(false);
      }
    };
    document.addEventListener('mousedown', handler);
    return () => document.removeEventListener('mousedown', handler);
  }, []);

  useEffect(() => {
    if (debounceRef.current) clearTimeout(debounceRef.current);
    if (!query.trim() || query.trim().length < 2) {
      setResults({ companies: [], drives: [], applicants: [] });
      setLoading(false);
      setError(null);
      return;
    }
    setLoading(true);
    setError(null);
    debounceRef.current = setTimeout(async () => {
      const q = query.trim().toLowerCase();
      try {
        const [companiesRes, drivesRes, applicantsRes] = await Promise.all([
          supabase.from('companies').select('id, name, industry, location').ilike('name', `%${q}%`).limit(5),
          supabase.from('placement_drives').select('id, title, companies(name)').ilike('title', `%${q}%`).eq('is_deleted', false).limit(5),
          // P0 CLS fix: email is sensitive under CLS — search by full_name only
          supabase.from('profiles_with_roles').select('id, full_name').ilike('full_name', `%${q}%`).eq('effective_role', 'student').eq('is_deleted', false).limit(5),
        ]);
        if (companiesRes.error) throw companiesRes.error;
        if (drivesRes.error) throw drivesRes.error;
        if (applicantsRes.error) throw applicantsRes.error;
        setResults({
          companies: companiesRes.data || [],
          drives: drivesRes.data || [],
          applicants: applicantsRes.data || [],
        });
        setShowDropdown(true);
      } catch (err) {
        logger.error('GlobalSearch query failed', { error: err?.message || String(err) });
        setError('Search failed. Please try again.');
        setResults({ companies: [], drives: [], applicants: [] });
      } finally {
        setLoading(false);
      }
    }, 300);
    return () => { if (debounceRef.current) clearTimeout(debounceRef.current); };
  }, [query]);

  const hasResults = results.companies.length > 0 || results.drives.length > 0 || results.applicants.length > 0;

  return (
    <div ref={containerRef} className="relative w-full max-w-md">
      <div className="relative">
        <MagnifyingGlassIcon className="absolute left-3 top-1/2 -translate-y-1/2 h-5 w-5 text-gray-400" />
        <input
          type="text"
          placeholder="Search companies, drives, applicants..."
          value={query}
          onChange={(e) => setQuery(e.target.value)}
          onFocus={() => { if (hasResults) setShowDropdown(true); }}
          onKeyDown={(e) => { if (e.key === 'Escape') setShowDropdown(false); }}
          className="w-full pl-10 pr-4 py-2 min-h-[44px] rounded-lg border border-gray-300 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
          data-testid="global-search-input"
        />
      </div>
      {showDropdown && (
        <div className="absolute top-full mt-1 w-full bg-white rounded-lg shadow-lg border border-gray-200 z-50 max-h-96 overflow-y-auto" data-testid="global-search-dropdown">
          {loading ? (
            <div className="p-4 text-sm text-gray-500 text-center">Searching...</div>
          ) : error ? (
            <div className="p-4 text-sm text-red-600 text-center" role="alert">{error}</div>
          ) : !hasResults ? (
            <div className="p-4 text-sm text-gray-500 text-center">No results found</div>
          ) : (
            <div className="py-2">
              {results.companies.length > 0 && (
                <div>
                  <div className="px-4 py-1 text-xs font-semibold text-gray-400 uppercase">Companies</div>
                  {results.companies.map((c) => (
                    <Link key={c.id} to={`/admin/companies/${c.id}`} onClick={() => { setShowDropdown(false); setQuery(''); }} className="block px-4 py-2 hover:bg-gray-50">
                      <div className="text-sm font-medium text-gray-900">{c.name}</div>
                      <div className="text-xs text-gray-500">{c.industry || '—'} · {c.location || '—'}</div>
                    </Link>
                  ))}
                </div>
              )}
              {results.drives.length > 0 && (
                <div>
                  <div className="px-4 py-1 text-xs font-semibold text-gray-400 uppercase">Drives</div>
                  {results.drives.map((d) => (
                    <Link key={d.id} to={`/admin/placement-drives/${d.id}`} onClick={() => { setShowDropdown(false); setQuery(''); }} className="block px-4 py-2 hover:bg-gray-50">
                      <div className="text-sm font-medium text-gray-900">{d.title}</div>
                      <div className="text-xs text-gray-500">{d.companies?.name || '—'}</div>
                    </Link>
                  ))}
                </div>
              )}
              {results.applicants.length > 0 && (
                <div>
                  <div className="px-4 py-1 text-xs font-semibold text-gray-400 uppercase">Applicants</div>
                  {results.applicants.map((a) => (
                    <div key={a.id} className="block px-4 py-2 hover:bg-gray-50">
                      <div className="text-sm font-medium text-gray-900">{a.full_name || '—'}</div>
                      <div className="text-xs text-gray-500">{a.email}</div>
                    </div>
                  ))}
                </div>
              )}
            </div>
          )}
        </div>
      )}
    </div>
  );
}
