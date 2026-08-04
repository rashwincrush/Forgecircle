import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { NewspaperIcon } from '@heroicons/react/24/outline';
import { fetchWidgetNews } from '../../api/news';
import logger from '../../utils/logger';

/**
 * NewsWidget — displays latest published news on the dashboard.
 * Wires the previously-unused fetchWidgetNews API function.
 */
export default function NewsWidget() {
  const [news, setNews] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    let cancelled = false;
    (async () => {
      try {
        const data = await fetchWidgetNews(5);
        if (!cancelled) setNews(data || []);
      } catch (err) {
        logger.error('NewsWidget fetch error:', err);
        if (!cancelled) setError(err);
      } finally {
        if (!cancelled) setLoading(false);
      }
    })();
    return () => { cancelled = true; };
  }, []);

  if (loading) {
    return (
      <div className="v3-card" style={{ padding: '20px' }} role="status" aria-live="polite">
        <div className="v3-card-header">
          <h2 style={{ display: 'flex', alignItems: 'center', gap: '8px', fontSize: '1rem' }}>
            <NewspaperIcon className="w-5 h-5 text-ocean-600" aria-hidden="true" />
            Latest News
          </h2>
        </div>
        <div className="fc-skeleton-list" aria-hidden="true">
          <div className="fc-skeleton-row" />
          <div className="fc-skeleton-row" />
          <div className="fc-skeleton-row" />
        </div>
      </div>
    );
  }

  if (error || news.length === 0) {
    return null; // Don't show empty widget — less clutter
  }

  return (
    <div className="v3-card" style={{ padding: '20px' }}>
      <div className="v3-card-header" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <h2 style={{ display: 'flex', alignItems: 'center', gap: '8px', fontSize: '1rem' }}>
          <NewspaperIcon className="w-5 h-5 text-ocean-600" />
          Latest News
        </h2>
        <Link to="/news" className="text-xs text-ocean-600 hover:text-ocean-700 font-medium">
          View all
        </Link>
      </div>
      <div className="fc-job-list">
        {news.map((item) => (
          <Link
            key={item.id}
            to={`/news/${item.slug || item.id}`}
            className="fc-job-row fc-clickable-row"
          >
            <div className="fc-job-info">
              <div className="fc-job-title" style={{ fontSize: '0.875rem' }}>
                {item.title}
              </div>
              <div className="fc-job-meta" style={{ fontSize: '0.75rem' }}>
                {item.category?.name || 'News'}
                {item.published_at && (
                  <> · {new Date(item.published_at).toLocaleDateString()}</>
                )}
              </div>
              {item.excerpt && (
                <div className="fc-job-meta" style={{ fontSize: '0.75rem', color: '#64748b', marginTop: '4px' }}>
                  {item.excerpt.length > 100 ? `${item.excerpt.slice(0, 100)}...` : item.excerpt}
                </div>
              )}
            </div>
            {item.featured && (
              <span className="fc-status-pill fc-status-active">Featured</span>
            )}
          </Link>
        ))}
      </div>
    </div>
  );
}
