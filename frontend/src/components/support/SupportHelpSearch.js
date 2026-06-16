import React, { useState, useCallback, useRef } from 'react';
import PropTypes from 'prop-types';
import { useSupportArticleSearch, useRecordSupportSearch } from '../../hooks/useSupportArticles';
import { getSupportContext } from '../../utils/supportContext';
import logger from '../../utils/logger';

export default function SupportHelpSearch({ onOpenReport }) {
  const [query, setQuery] = useState('');
  const [submittedQuery, setSubmittedQuery] = useState('');
  const debounceRef = useRef(null);

  const ctx = getSupportContext();

  const { data: results, isLoading } = useSupportArticleSearch({
    query: submittedQuery,
    module: ctx.module,
    limit: 10,
  });

  const { mutate: recordSearch } = useRecordSupportSearch();

  const handleSearch = useCallback((raw) => {
    const trimmed = raw.trim();
    setQuery(raw);

    if (debounceRef.current) clearTimeout(debounceRef.current);
    debounceRef.current = setTimeout(() => {
      if (trimmed.length > 0) {
        setSubmittedQuery(trimmed);
      } else {
        setSubmittedQuery('');
      }
    }, 350);
  }, []);

  // Log search only after we have results (not on every keystroke)
  const handleResultClick = useCallback((article) => {
    try {
      recordSearch({
        query: submittedQuery,
        page: ctx.route_path,
        module: ctx.module,
        results_count: results?.length || 0,
        clicked_article_id: article?.id,
      });
    } catch (e) {
      logger.error('record_search click error:', e);
    }
  }, [submittedQuery, ctx.module, ctx.route_path, results, recordSearch]);

  const list = results || [];
  const hasSearched = submittedQuery.length > 0;

  return (
    <div className="space-y-3">
      <div>
        <label htmlFor="help-search" className="sr-only">Search help articles</label>
        <input
          id="help-search"
          type="text"
          value={query}
          onChange={(e) => handleSearch(e.target.value)}
          placeholder="Search help articles…"
          className="block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 text-sm"
          autoComplete="off"
        />
      </div>

      {isLoading && (
        <div className="text-sm text-gray-500 py-2" role="status" aria-live="polite">Searching…</div>
      )}

      {!isLoading && hasSearched && list.length === 0 && (
        <div className="text-sm text-gray-500 py-4 text-center space-y-2">
          <p>No help article found for “{submittedQuery}”.</p>
          {onOpenReport && (
            <button
              type="button"
              onClick={() => onOpenReport('question')}
              className="inline-block text-indigo-600 hover:text-indigo-800 text-xs font-medium focus:outline-none focus:ring-2 focus:ring-indigo-500 rounded px-1"
            >
              Create a support ticket →
            </button>
          )}
        </div>
      )}

      {!hasSearched && list.length === 0 && (
        <div className="text-xs text-gray-400 py-2">
          Type a keyword above to search help articles, or use the Report tab to ask us directly.
        </div>
      )}

      {list.length > 0 && (
        <ul className="space-y-2 max-h-72 overflow-y-auto pr-1" aria-label="Search results">
          {list.map((article) => (
            <li key={article.id}>
              <button
                type="button"
                onClick={() => handleResultClick(article)}
                className="w-full text-left rounded-md border border-gray-100 bg-white px-3 py-2 hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-offset-1 transition"
              >
                <p className="text-sm font-medium text-indigo-700">{article.title}</p>
                {article.module && (
                  <span className="mt-0.5 inline-block rounded bg-gray-100 px-1.5 py-0.5 text-xs text-gray-600">{article.module}</span>
                )}
                <p className="mt-1 text-xs text-gray-500 line-clamp-2">{article.snippet}</p>
              </button>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}

SupportHelpSearch.propTypes = {
  onOpenReport: PropTypes.func,
};
