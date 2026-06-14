import React, { useState, useEffect, useCallback, useRef } from 'react';
import { Link } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import { supabase } from '../utils/supabase';
import { Breadcrumbs } from '../components/ui/Breadcrumbs';
import { Skeleton } from '../components/ui/skeleton';
import {
  Newspaper,
  Calendar,
  User,
  ChevronRight,
  Search,
  Filter,
  Tag,
  Eye,
  ChevronDown
} from 'lucide-react';
import { format } from 'date-fns';
import { cn } from '../lib/utils';

export default function NewsPage() {
  const [news, setNews] = useState([]);
  const [categories, setCategories] = useState([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedCategory, setSelectedCategory] = useState('all');
  const [error, setError] = useState(null);
  const [page, setPage] = useState(1);
  const [hasMore, setHasMore] = useState(false);
  const searchTimeoutRef = useRef(null);

  const fetchNews = useCallback(async (append = false, offset = 0) => {
    setLoading(true);
    setError(null);
    try {
      const limit = 20;

      let query = supabase
        .from('news')
        .select(`
          id, title, slug, excerpt, content, featured, view_count, featured_image_url, published_at, created_at,
          author:author_id(id, full_name, avatar_url),
          category:category_id(id, name, slug)
        `, { count: 'exact' })
        .eq('status', 'published')
        .or(`expires_at.is.null,expires_at.gte.${new Date().toISOString()}`)
        .order('featured', { ascending: false })
        .order('created_at', { ascending: false })
        .range(offset, offset + limit - 1);

      if (selectedCategory && selectedCategory !== 'all') {
        query = query.eq('category_id', selectedCategory);
      }

      if (searchQuery.trim()) {
        query = query.or(`title.ilike.%${searchQuery}%,excerpt.ilike.%${searchQuery}%`);
      }

      const { data, error: fetchError, count } = await query;
      if (fetchError) throw fetchError;
      const fetched = data || [];
      setNews(prev => append ? [...prev, ...fetched] : fetched);
      setHasMore(count ? offset + fetched.length < count : false);
      if (!append) setPage(1);
    } catch (err) {
      setError(err.message);
      toast.error('Failed to load news');
    } finally {
      setLoading(false);
    }
  }, [searchQuery, selectedCategory]);

  const fetchCategories = useCallback(async () => {
    try {
      const { data, error } = await supabase
        .from('news_categories')
        .select('id, name, slug')
        .order('name');
      if (error) throw error;
      setCategories(data || []);
    } catch (err) {
      // Non-critical: silently fail
    }
  }, []);

  useEffect(() => {
    fetchCategories();
  }, [fetchCategories]);

  useEffect(() => {
    fetchNews(false, 0);
  // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [selectedCategory]);

  // Debounced search
  useEffect(() => {
    if (searchTimeoutRef.current) clearTimeout(searchTimeoutRef.current);
    searchTimeoutRef.current = setTimeout(() => {
      fetchNews(false, 0);
    }, 350);
    return () => {
      if (searchTimeoutRef.current) clearTimeout(searchTimeoutRef.current);
    };
  // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [searchQuery]);

  const handleSearch = (e) => {
    e.preventDefault();
    fetchNews(false, 0);
  };

  const featuredNews = news.filter((n) => n.featured);
  const regularNews = news.filter((n) => !n.featured);

  return (
    <div className="max-w-6xl mx-auto">
      <Breadcrumbs items={[{ label: 'News' }]} />

      {/* Header */}
      <div className="mb-6">
        <h1 className="text-2xl font-bold text-gray-900 flex items-center gap-2">
          <Newspaper className="w-7 h-7 text-ocean-600" />
          News & Announcements
        </h1>
        <p className="text-gray-600 mt-1">Stay updated with the latest institutional news</p>
      </div>

      {/* Search & Filter */}
      <div className="bg-white rounded-xl shadow-sm border border-gray-200 p-4 mb-6">
        <form onSubmit={handleSearch} className="flex flex-col sm:flex-row gap-3">
          <div className="relative flex-1">
            <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
            <input
              type="text"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder="Search news..."
              className="w-full pl-10 pr-4 py-2 rounded-lg border border-gray-200 focus:outline-none focus:ring-2 focus:ring-ocean-500 text-sm"
            />
          </div>
          <div className="flex items-center gap-2">
            <Filter className="w-4 h-4 text-gray-400" />
            <select
              value={selectedCategory}
              onChange={(e) => setSelectedCategory(e.target.value)}
              className="px-3 py-2 rounded-lg border border-gray-200 text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500 bg-white"
            >
              <option value="all">All Categories</option>
              {categories.map((cat) => (
                <option key={cat.id} value={cat.id}>{cat.name}</option>
              ))}
            </select>
          </div>
        </form>
      </div>

      {/* Loading State */}
      {loading && (
        <div className="space-y-4">
          {[1, 2, 3].map((i) => (
            <div key={i} className="bg-white rounded-xl p-6 border border-gray-200">
              <Skeleton className="h-6 w-2/3 mb-3" />
              <Skeleton className="h-4 w-full mb-2" />
              <Skeleton className="h-4 w-3/4" />
            </div>
          ))}
        </div>
      )}

      {/* Error State */}
      {!loading && error && (
        <div className="bg-red-50 border border-red-200 rounded-xl p-6 text-center">
          <p className="text-red-700 mb-3">{error}</p>
          <button
            onClick={fetchNews}
            className="px-4 py-2 bg-ocean-600 text-white rounded-lg hover:bg-ocean-700 text-sm"
          >
            Retry
          </button>
        </div>
      )}

      {/* Empty State */}
      {!loading && !error && news.length === 0 && (
        <div className="bg-white rounded-xl border border-gray-200 p-12 text-center">
          <Newspaper className="w-12 h-12 text-gray-300 mx-auto mb-3" />
          <h3 className="text-lg font-medium text-gray-900 mb-1">No news yet</h3>
          <p className="text-gray-500">Check back later for updates</p>
        </div>
      )}

      {/* Featured News */}
      {!loading && featuredNews.length > 0 && (
        <div className="mb-6">
          <h2 className="text-sm font-semibold text-gray-500 uppercase tracking-wide mb-3 flex items-center gap-2">
            <Tag className="w-4 h-4" />
            Featured
          </h2>
          <div className="grid gap-4">
            {featuredNews.map((item) => (
              <NewsCard key={item.id} item={item} featured />
            ))}
          </div>
        </div>
      )}

      {/* Regular News */}
      {!loading && regularNews.length > 0 && (
        <div>
          <h2 className="text-sm font-semibold text-gray-500 uppercase tracking-wide mb-3">
            Latest
          </h2>
          <div className="grid gap-4">
            {regularNews.map((item) => (
              <NewsCard key={item.id} item={item} />
            ))}
          </div>
        </div>
      )}

      {/* Load More */}
      {!loading && hasMore && (
        <div className="mt-6 text-center">
          <button
            onClick={() => {
              const nextPage = page + 1;
              setPage(nextPage);
              fetchNews(true, (nextPage - 1) * 20);
            }}
            disabled={loading}
            className="inline-flex items-center gap-2 px-5 py-2.5 bg-white border border-gray-200 rounded-lg text-sm text-gray-700 hover:bg-gray-50 transition-colors disabled:opacity-50"
          >
            <ChevronDown className="w-4 h-4" />
            Load more
          </button>
        </div>
      )}
    </div>
  );
}

function NewsCard({ item, featured = false }) {
  return (
    <Link to={`/news/${item.slug}`} className="block">
      <article
        className={cn(
          'bg-white rounded-xl border border-gray-200 overflow-hidden hover:shadow-md transition-shadow cursor-pointer',
          featured && 'border-ocean-200 bg-ocean-50/30'
        )}
      >
      {item.featured_image_url && (
        <div className={cn('w-full overflow-hidden', featured ? 'h-48' : 'h-40')}>
          <img
            src={item.featured_image_url}
            alt={item.title}
            className="w-full h-full object-cover"
            loading="lazy"
          />
        </div>
      )}
      <div className="p-5">
        <div className="flex items-start justify-between gap-4">
          <div className="flex-1 min-w-0">
            <div className="flex items-center gap-2 mb-2 flex-wrap">
              {item.category && (
                <span className="px-2 py-0.5 bg-ocean-100 text-ocean-700 text-xs font-medium rounded-full">
                  {item.category.name}
                </span>
              )}
              {featured && (
                <span className="px-2 py-0.5 bg-amber-100 text-amber-700 text-xs font-medium rounded-full">
                  Featured
                </span>
              )}
            </div>
            <h3 className="text-lg font-semibold text-gray-900 mb-2 leading-tight">
              {item.title}
            </h3>
            {item.excerpt && (
              <p className="text-gray-600 text-sm mb-3 line-clamp-2">{item.excerpt}</p>
            )}
            <div className="flex items-center gap-4 text-xs text-gray-500 flex-wrap">
              {item.author && (
                <span className="flex items-center gap-1">
                  <User className="w-3 h-3" />
                  {item.author.full_name}
                </span>
              )}
              {item.published_at && (
                <span className="flex items-center gap-1">
                  <Calendar className="w-3 h-3" />
                  {format(new Date(item.published_at), 'MMM d, yyyy')}
                </span>
              )}
              <span className="flex items-center gap-1">
                <Eye className="w-3 h-3" />
                {item.view_count} views
              </span>
            </div>
          </div>
          <ChevronRight className="w-5 h-5 text-gray-400 flex-shrink-0 mt-1" />
        </div>
      </div>
      </article>
    </Link>
  );
}
