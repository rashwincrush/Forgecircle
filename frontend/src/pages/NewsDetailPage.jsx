import React, { useState, useEffect } from 'react';
import { useParams, useNavigate, Link } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import { supabase } from '../utils/supabase';
import { useAuth } from '../contexts/AuthContext';
import { Skeleton } from '../components/ui/skeleton';
import {
  ArrowLeft, Calendar, Eye, Share2
} from 'lucide-react';
import { format } from 'date-fns';

export default function NewsDetailPage() {
  const { slug } = useParams();
  const navigate = useNavigate();
  const { user, loading: authLoading } = useAuth();
  const [article, setArticle] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    // Wait for auth to hydrate before fetching — prevents anon-role RLS miss
    if (authLoading) return;

    const fetchArticle = async () => {
      setLoading(true);
      setError(null);
      try {
        const { data: rows, error: fetchError } = await supabase
          .from('news')
          .select(`
            id, title, slug, excerpt, content, featured, status, view_count, featured_image_url,
            published_at, created_at, updated_at, group_id,
            author:author_id(id, full_name, avatar_url),
            category:category_id(id, name, slug)
          `)
          .eq('slug', slug)
          .limit(1);

        if (fetchError) {
          // eslint-disable-next-line no-console
          console.error('NewsDetail fetchError:', fetchError);
          throw fetchError;
        }
        const row = rows?.[0] || null;
        if (!row) {
          // eslint-disable-next-line no-console
          console.error('NewsDetail: no row for slug:', slug);
          throw new Error('Article not found');
        }
        setArticle(row);

        // Track view via news_views (RLS allows insert for authenticated users)
        // Rate-limited to once per article per 5 minutes per device
        if (user?.id) {
          try {
            const throttleKey = `news_view_${row.id}`;
            const lastView = localStorage.getItem(throttleKey);
            const now = Date.now();
            const FIVE_MINUTES = 5 * 60 * 1000;
            if (!lastView || now - parseInt(lastView, 10) > FIVE_MINUTES) {
              localStorage.setItem(throttleKey, String(now));
              supabase
                .from('news_views')
                .insert({ news_id: row.id, user_id: user.id })
                .then(() => {}) // deduplicated by UNIQUE constraint; ignore conflict
                .catch(() => {});
            }
          } catch {
            // localStorage may be unavailable in some contexts; fire-and-forget fallback
            supabase
              .from('news_views')
              .insert({ news_id: row.id, user_id: user.id })
              .then(() => {})
              .catch(() => {});
          }
        }
      } catch (err) {
        // eslint-disable-next-line no-console
        console.error('NewsDetail catch:', err);
        setError(err.message || 'Failed to load article');
      } finally {
        setLoading(false);
      }
    };

    if (slug) fetchArticle();
  }, [slug, user?.id, authLoading]);

  const handleShare = async () => {
    try {
      await navigator.clipboard.writeText(window.location.href);
      toast.success('Link copied to clipboard');
    } catch {
      toast.error('Could not copy link');
    }
  };

  if (loading) {
    return (
      <div className="max-w-3xl mx-auto px-4 py-8">
        <Skeleton className="h-6 w-32 mb-6" />
        <Skeleton className="h-64 w-full rounded-xl mb-6" />
        <Skeleton className="h-8 w-3/4 mb-4" />
        <Skeleton className="h-4 w-full mb-2" />
        <Skeleton className="h-4 w-full mb-2" />
        <Skeleton className="h-4 w-2/3" />
      </div>
    );
  }

  if (error || !article) {
    return (
      <div className="max-w-3xl mx-auto px-4 py-16 text-center">
        <h2 className="text-xl font-semibold text-gray-900 mb-2">Article not found</h2>
        <p className="text-gray-500 mb-6">The announcement you are looking for may have been removed or is unavailable.</p>
        <Link
          to="/news"
          className="inline-flex items-center gap-2 px-4 py-2 bg-ocean-600 text-white rounded-lg text-sm font-medium hover:bg-ocean-700 transition-colors"
        >
          <ArrowLeft className="w-4 h-4" />
          Back to News
        </Link>
      </div>
    );
  }

  return (
    <div className="max-w-3xl mx-auto px-4 py-6">
      {/* Back link */}
      <button
        onClick={() => navigate(-1)}
        className="inline-flex items-center gap-1 text-sm text-gray-500 hover:text-gray-800 mb-6 transition-colors"
      >
        <ArrowLeft className="w-4 h-4" />
        Back
      </button>

      {/* Hero image */}
      {article.featured_image_url && (
        <div className="w-full h-64 md:h-80 rounded-xl overflow-hidden mb-6">
          <img
            src={article.featured_image_url}
            alt={article.title}
            className="w-full h-full object-cover"
          />
        </div>
      )}

      {/* Meta */}
      <div className="flex items-center gap-2 flex-wrap mb-3">
        {article.category && (
          <span className="px-2.5 py-1 bg-ocean-100 text-ocean-700 text-xs font-medium rounded-full">
            {article.category.name}
          </span>
        )}
        {article.featured && (
          <span className="px-2.5 py-1 bg-amber-100 text-amber-700 text-xs font-medium rounded-full">
            Featured
          </span>
        )}
      </div>

      {/* Title */}
      <h1 className="text-2xl md:text-3xl font-bold text-gray-900 mb-4 leading-tight">
        {article.title}
      </h1>

      {/* Author + date + views */}
      <div className="flex items-center justify-between flex-wrap gap-3 pb-6 border-b border-gray-200 mb-6">
        <div className="flex items-center gap-3">
          {article.author && (
            <>
              <img
                src={article.author.avatar_url || '/default-avatar.svg'}
                alt={article.author.full_name}
                className="w-9 h-9 rounded-full object-cover"
              />
              <div>
                <p className="text-sm font-medium text-gray-900">{article.author.full_name}</p>
                <div className="flex items-center gap-3 text-xs text-gray-500">
                  <span className="flex items-center gap-1">
                    <Calendar className="w-3 h-3" />
                    {article.published_at
                      ? format(new Date(article.published_at), 'MMM d, yyyy')
                      : format(new Date(article.created_at), 'MMM d, yyyy')}
                  </span>
                  <span className="flex items-center gap-1">
                    <Eye className="w-3 h-3" />
                    {article.view_count} views
                  </span>
                </div>
              </div>
            </>
          )}
        </div>
        <div className="flex items-center gap-2">
          <button
            onClick={handleShare}
            className="p-2 rounded-lg text-gray-400 hover:bg-gray-100 transition-colors"
            title="Share"
          >
            <Share2 className="w-5 h-5" />
          </button>
        </div>
      </div>

      {/* Content */}
      <div className="prose prose-gray max-w-none">
        {article.excerpt && (
          <p className="text-lg text-gray-600 font-medium mb-6 leading-relaxed">
            {article.excerpt}
          </p>
        )}
        <div className="text-gray-800 text-base leading-relaxed whitespace-pre-wrap">
          {article.content}
        </div>
      </div>
    </div>
  );
}
