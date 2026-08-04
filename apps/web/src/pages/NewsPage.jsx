import React, { useState, useEffect, useCallback, useRef } from 'react';
import { Link } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import { Breadcrumbs } from '../components/common/Breadcrumbs';
import { Skeleton } from '../components/ui/skeleton';
import {
  Newspaper,
  Calendar,
  User,
  ChevronRight,
  Search,
  Filter,
  Eye,
  ChevronDown,
  Clock,
  Sparkles,
  X,
  TrendingUp,
} from 'lucide-react';
import { format } from 'date-fns';
import { cn } from '../lib/utils';
import { fetchPublishedNews, fetchNewsCategories } from '../api/news';
import ShimmerImage from '../components/common/ShimmerImage';
import {
  getCategoryStyle,
  estimateReadingTime,
  formatRelativeTime,
} from '../lib/newsUI';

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
      const result = await fetchPublishedNews({
        categoryId: selectedCategory,
        search: searchQuery,
        offset,
        limit: 20,
      });
      setNews((prev) => (append ? [...prev, ...result.items] : result.items));
      setHasMore(result.count ? offset + result.items.length < result.count : false);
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
      const data = await fetchNewsCategories();
      setCategories(data);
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

  const heroFeatured = featuredNews[0];
  const subFeatured = featuredNews.slice(1);

  return (
    <div className="max-w-7xl mx-auto">
      <Breadcrumbs items={[{ label: 'News' }]} />

      {/* Header */}
      <div className="mb-8">
        <div className="flex items-center gap-3 mb-2">
          <div className="w-10 h-10 rounded-xl bg-ocean-100 flex items-center justify-center">
            <Newspaper className="w-5 h-5 text-ocean-600" />
          </div>
          <h1 className="text-3xl md:text-4xl font-bold text-gray-900 font-serif tracking-tight">
            News & Announcements
          </h1>
        </div>
        <p className="text-gray-500 mt-1 text-lg max-w-2xl">
          Stay updated with the latest stories, events, and opportunities from your alumni community.
        </p>
      </div>

      {/* Search & Filter Bar */}
      <div className="bg-white rounded-2xl shadow-sm border border-gray-200/80 p-4 mb-8 sticky top-2 z-10 backdrop-blur-sm bg-white/95">
        <form onSubmit={handleSearch} className="flex flex-col gap-4">
          {/* Search */}
          <div className="relative">
            <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
            <input
              type="text"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder="Search articles, events, announcements..."
              aria-label="Search articles, events, and announcements"
              className="w-full pl-10 pr-10 py-2.5 rounded-xl border border-gray-200 focus:outline-none focus:ring-2 focus:ring-ocean-500/20 focus:border-ocean-400 text-sm transition-all"
            />
            {searchQuery && (
              <button
                type="button"
                onClick={() => setSearchQuery('')}
                className="absolute right-3 top-1/2 -translate-y-1/2 p-0.5 rounded-full hover:bg-gray-100 text-gray-400 hover:text-gray-600 transition-colors"
              >
                <X className="w-3.5 h-3.5" />
              </button>
            )}
          </div>

          {/* Category Pills */}
          <div className="flex items-center gap-2 overflow-x-auto pb-1 scrollbar-hide">
            <Filter className="w-4 h-4 text-gray-400 shrink-0" />
            <button
              type="button"
              onClick={() => setSelectedCategory('all')}
              className={cn(
                'px-3.5 py-1.5 rounded-full text-sm font-medium whitespace-nowrap transition-all border',
                selectedCategory === 'all'
                  ? 'bg-ocean-600 text-white border-ocean-600 shadow-sm'
                  : 'bg-white text-gray-600 border-gray-200 hover:border-ocean-300 hover:text-ocean-700'
              )}
            >
              All Categories
            </button>
            {categories.map((cat) => {
              const style = getCategoryStyle(cat.name);
              const active = selectedCategory === cat.id;
              return (
                <button
                  key={cat.id}
                  type="button"
                  onClick={() => setSelectedCategory(cat.id)}
                  className={cn(
                    'px-3.5 py-1.5 rounded-full text-sm font-medium whitespace-nowrap transition-all border',
                    active
                      ? `${style.accent} text-white border-transparent shadow-sm`
                      : `bg-white ${style.text} border-gray-200 hover:${style.border} hover:${style.soft}`
                  )}
                >
                  {cat.name}
                </button>
              );
            })}
          </div>
        </form>
      </div>

      {/* Loading State */}
      {loading && news.length === 0 && (
        <div className="space-y-8">
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
            <Skeleton className="h-80 rounded-2xl" />
            <div className="space-y-4">
              <Skeleton className="h-36 rounded-2xl" />
              <Skeleton className="h-36 rounded-2xl" />
            </div>
          </div>
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6">
            {[1, 2, 3, 4, 5, 6].map((i) => (
              <div key={i} className="bg-white rounded-2xl border border-gray-100 overflow-hidden">
                <Skeleton className="h-48 w-full" />
                <div className="p-5 space-y-3">
                  <Skeleton className="h-4 w-20" />
                  <Skeleton className="h-5 w-3/4" />
                  <Skeleton className="h-4 w-full" />
                  <Skeleton className="h-4 w-2/3" />
                </div>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* Error State */}
      {!loading && error && (
        <div className="bg-red-50 border border-red-100 rounded-2xl p-8 text-center">
          <div className="w-12 h-12 bg-red-100 rounded-full flex items-center justify-center mx-auto mb-3">
            <TrendingUp className="w-6 h-6 text-red-600" />
          </div>
          <p className="text-red-700 mb-4 font-medium">{error}</p>
          <button
            onClick={() => fetchNews(false, 0)}
            className="px-5 py-2.5 bg-ocean-600 text-white rounded-xl hover:bg-ocean-700 text-sm font-medium transition-colors shadow-sm"
          >
            Retry
          </button>
        </div>
      )}

      {/* Empty State */}
      {!loading && !error && news.length === 0 && (
        <div className="bg-white rounded-2xl border border-gray-100 p-16 text-center">
          <div className="w-16 h-16 bg-gray-50 rounded-2xl flex items-center justify-center mx-auto mb-4">
            <Newspaper className="w-8 h-8 text-gray-300" />
          </div>
          <h3 className="text-xl font-bold text-gray-900 mb-2 font-serif">
            {searchQuery ? `No results for "${searchQuery}"` :
              selectedCategory !== 'all' ? `No articles in "${categories.find((c) => c.id === selectedCategory)?.name || 'this category'}"` :
              'No articles yet'}
          </h3>
          <p className="text-gray-500 max-w-md mx-auto mb-6">
            {searchQuery ? 'Try a different search term or browse all categories.' :
              selectedCategory !== 'all' ? 'This category does not have any articles right now.' :
              'We are curating the latest updates for you. Check back soon for news, events, and announcements.'}
          </p>
          {(searchQuery || selectedCategory !== 'all') && (
            <button
              onClick={() => { setSearchQuery(''); setSelectedCategory('all'); }}
              className="inline-flex items-center gap-2 px-5 py-2.5 bg-ocean-600 text-white rounded-xl text-sm font-medium hover:bg-ocean-700 transition-colors shadow-sm"
            >
              <X className="w-4 h-4" />
              Clear filters
            </button>
          )}
        </div>
      )}

      {/* Featured Section */}
      {!loading && featuredNews.length > 0 && (
        <div className="mb-10">
          <div className="flex items-center gap-2 mb-5">
            <Sparkles className="w-5 h-5 text-slate-500" />
            <h2 className="text-sm font-bold text-gray-900 uppercase tracking-widest">
              Featured
            </h2>
            <div className="h-px flex-1 bg-gray-100" />
          </div>

          <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
            {/* Hero Featured */}
            {heroFeatured && (
              <Link
                to={`/news/${heroFeatured.slug}`}
                className="group relative block rounded-2xl overflow-hidden aspect-[16/10] lg:aspect-auto lg:row-span-2 bg-gray-900"
                aria-label={`Read featured article: ${heroFeatured.title}`}
              >
                {heroFeatured.featured_image_url ? (
                  <ShimmerImage
                    src={heroFeatured.featured_image_url}
                    alt={heroFeatured.title}
                    containerClassName="absolute inset-0 w-full h-full"
                    className="transition-transform duration-700 group-hover:scale-105"
                    loading="eager"
                  />
                ) : (
                  <div className="absolute inset-0 bg-gray-800" />
                )}
                <div className="absolute inset-0 bg-black/40 group-hover:bg-black/50 transition-colors duration-300" />
                <div className="absolute inset-0 bg-gradient-to-t from-black/80 via-black/20 to-transparent" />

                <div className="absolute bottom-0 left-0 right-0 p-6 md:p-8">
                  <div className="flex items-center gap-2 mb-3">
                    {heroFeatured.category && (
                      <span className={cn(
                        'px-2.5 py-1 rounded-full text-xs font-semibold',
                        getCategoryStyle(heroFeatured.category.name).bg,
                        getCategoryStyle(heroFeatured.category.name).text
                      )}>
                        {heroFeatured.category.name}
                      </span>
                    )}
                    <span className="px-2.5 py-1 rounded-full text-xs font-semibold bg-slate-100 text-slate-700">
                      <Sparkles className="w-3 h-3 inline mr-1" />
                      Featured
                    </span>
                  </div>
                  <h3 className="text-2xl md:text-3xl font-bold text-white font-serif leading-tight mb-3 group-hover:text-ocean-100 transition-colors">
                    {heroFeatured.title}
                  </h3>
                  <p className="text-white/80 text-sm md:text-base line-clamp-2 mb-4 max-w-xl">
                    {heroFeatured.excerpt || heroFeatured.content?.replace(/<[^>]*>/g, ' ')}
                  </p>
                  <div className="flex items-center gap-4 text-white/70 text-sm">
                    <span className="flex items-center gap-1.5">
                      <Calendar className="w-3.5 h-3.5" />
                      {heroFeatured.published_at
                        ? format(new Date(heroFeatured.published_at), 'MMM d, yyyy')
                        : format(new Date(heroFeatured.created_at), 'MMM d, yyyy')}
                    </span>
                    <span className="flex items-center gap-1.5">
                      <Clock className="w-3.5 h-3.5" />
                      {estimateReadingTime(heroFeatured.content)} min read
                    </span>
                    <span className="flex items-center gap-1.5">
                      <Eye className="w-3.5 h-3.5" />
                      {heroFeatured.view_count?.toLocaleString?.() || heroFeatured.view_count || 0}
                    </span>
                  </div>
                </div>
              </Link>
            )}

            {/* Sub Featured */}
            <div className="flex flex-col gap-6">
              {subFeatured.map((item) => (
                <Link
                  key={item.id}
                  to={`/news/${item.slug}`}
                  className="group flex flex-col sm:flex-row gap-5 bg-white rounded-2xl border border-gray-100 p-4 hover:border-ocean-200 hover:shadow-lg transition-all duration-300"
                  aria-label={`Read article: ${item.title}`}
                >
                  {item.featured_image_url ? (
                    <div className="sm:w-44 md:w-52 shrink-0 overflow-hidden rounded-xl">
                      <ShimmerImage
                        src={item.featured_image_url}
                        alt={item.title}
                        containerClassName="w-full h-40 sm:h-32"
                        className="transition-transform duration-500 group-hover:scale-105"
                        loading="lazy"
                      />
                    </div>
                  ) : (
                    <div className="sm:w-44 md:w-52 shrink-0 h-40 sm:h-32 rounded-xl bg-gray-50 flex items-center justify-center">
                      <Newspaper className="w-8 h-8 text-gray-300" />
                    </div>
                  )}
                  <div className="flex-1 min-w-0 flex flex-col justify-center">
                    <div className="flex items-center gap-2 mb-2">
                      {item.category && (
                        <span className={cn(
                          'px-2 py-0.5 rounded-full text-[11px] font-semibold uppercase tracking-wide',
                          getCategoryStyle(item.category.name).bg,
                          getCategoryStyle(item.category.name).text
                        )}>
                          {item.category.name}
                        </span>
                      )}
                      <span className="px-2 py-0.5 rounded-full text-[11px] font-semibold uppercase tracking-wide bg-slate-100 text-slate-700">
                        Featured
                      </span>
                    </div>
                    <h3 className="text-lg font-bold text-gray-900 font-serif line-clamp-2 mb-2 group-hover:text-ocean-700 transition-colors">
                      {item.title}
                    </h3>
                    <p className="text-gray-500 text-sm line-clamp-2 mb-3">
                      {item.excerpt || item.content?.replace(/<[^>]*>/g, ' ')}
                    </p>
                    <div className="flex items-center gap-3 text-xs text-gray-400 mt-auto">
                      <span className="flex items-center gap-1">
                        <Clock className="w-3 h-3" />
                        {estimateReadingTime(item.content)} min
                      </span>
                      <span>{formatRelativeTime(item.published_at || item.created_at)}</span>
                      <span className="flex items-center gap-1 ml-auto text-ocean-600 font-medium opacity-0 group-hover:opacity-100 transition-opacity">
                        Read <ChevronRight className="w-3 h-3" />
                      </span>
                    </div>
                  </div>
                </Link>
              ))}
            </div>
          </div>
        </div>
      )}

      {/* Regular News */}
      {!loading && regularNews.length > 0 && (
        <div>
          <div className="flex items-center gap-2 mb-6">
            <TrendingUp className="w-5 h-5 text-ocean-500" />
            <h2 className="text-sm font-bold text-gray-900 uppercase tracking-widest">
              Latest
            </h2>
            <div className="h-px flex-1 bg-gray-100" />
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6" role="feed" aria-label="Latest news articles">
            {regularNews.map((item) => (
              <Link
                key={item.id}
                to={`/news/${item.slug}`}
                className="group flex flex-col bg-white rounded-2xl border border-gray-100 overflow-hidden hover:border-ocean-200 hover:shadow-xl hover:-translate-y-1 transition-all duration-300"
                aria-label={`Read article: ${item.title}`}
              >
                {/* Image */}
                <div className="relative aspect-[4/3] overflow-hidden bg-gray-50">
                  {item.featured_image_url ? (
                    <ShimmerImage
                      src={item.featured_image_url}
                      alt={item.title}
                      containerClassName="w-full h-full"
                      className="transition-transform duration-700 group-hover:scale-105"
                      loading="lazy"
                    />
                  ) : (
                    <div className="w-full h-full flex items-center justify-center">
                      <Newspaper className="w-10 h-10 text-gray-200" />
                    </div>
                  )}
                  {/* Category badge on image */}
                  {item.category && (
                    <div className="absolute top-3 left-3">
                      <span className={cn(
                        'px-2.5 py-1 rounded-lg text-xs font-bold backdrop-blur-md shadow-sm',
                        'bg-white/90 text-gray-800'
                      )}>
                        {item.category.name}
                      </span>
                    </div>
                  )}
                </div>

                {/* Content */}
                <div className="p-5 flex flex-col flex-1">
                  <h3 className="text-lg font-bold text-gray-900 font-serif line-clamp-2 mb-2 group-hover:text-ocean-700 transition-colors leading-snug">
                    {item.title}
                  </h3>
                  <p className="text-gray-500 text-sm line-clamp-2 mb-4 flex-1">
                    {item.excerpt || item.content?.replace(/<[^>]*>/g, ' ')}
                  </p>

                  {/* Meta */}
                  <div className="flex items-center justify-between pt-4 border-t border-gray-50">
                    <div className="flex items-center gap-2.5">
                      {item.author?.avatar_url ? (
                        <img
                          src={item.author.avatar_url}
                          alt={item.author.full_name}
                          className="w-7 h-7 rounded-full object-cover ring-2 ring-white shadow-sm"
                        />
                      ) : (
                        <div className="w-7 h-7 rounded-full bg-gray-100 flex items-center justify-center ring-2 ring-white shadow-sm">
                          <User className="w-3.5 h-3.5 text-gray-400" />
                        </div>
                      )}
                      <div className="min-w-0">
                        <p className="text-xs font-medium text-gray-900 truncate">{item.author?.full_name}</p>
                        <p className="text-[11px] text-gray-400">{formatRelativeTime(item.published_at || item.created_at)}</p>
                      </div>
                    </div>
                    <div className="flex items-center gap-2 text-gray-400 text-xs shrink-0">
                      <span className="flex items-center gap-1">
                        <Clock className="w-3 h-3" />
                        {estimateReadingTime(item.content)}m
                      </span>
                      <span className="flex items-center gap-1">
                        <Eye className="w-3 h-3" />
                        {item.view_count || 0}
                      </span>
                    </div>
                  </div>
                </div>
              </Link>
            ))}
          </div>
        </div>
      )}

      {/* Load More */}
      {!loading && hasMore && (
        <div className="mt-10 text-center">
          <button
            onClick={() => {
              const nextPage = page + 1;
              setPage(nextPage);
              fetchNews(true, (nextPage - 1) * 20);
            }}
            disabled={loading}
            className="inline-flex items-center gap-2 px-6 py-3 bg-white border border-gray-200 rounded-xl text-sm font-medium text-gray-700 hover:bg-gray-50 hover:border-gray-300 hover:shadow-sm transition-all disabled:opacity-50"
          >
            <ChevronDown className="w-4 h-4" />
            Load more articles
          </button>
        </div>
      )}
    </div>
  );
}
