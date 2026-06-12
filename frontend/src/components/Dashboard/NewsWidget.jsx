import { useEffect, useState, memo } from "react";
import { Link } from "react-router-dom";
import { supabase } from "../../utils/supabase";
import {
  NewspaperIcon,
  StarIcon,
  UserIcon,
  ClockIcon,
  ChevronRightIcon,
} from '@heroicons/react/24/outline';

function formatRelativeTime(dateString) {
  if (!dateString) return '';
  const date = new Date(dateString);
  const now = new Date();
  const seconds = Math.floor((now - date) / 1000);
  if (seconds < 60) return 'just now';
  const minutes = Math.floor(seconds / 60);
  if (minutes < 60) return `${minutes} min${minutes > 1 ? 's' : ''} ago`;
  const hours = Math.floor(minutes / 60);
  if (hours < 24) return `${hours} hour${hours > 1 ? 's' : ''} ago`;
  const days = Math.floor(hours / 24);
  if (days < 7) return `${days} day${days > 1 ? 's' : ''} ago`;
  const weeks = Math.floor(days / 7);
  return `${weeks} week${weeks > 1 ? 's' : ''} ago`;
}

function NewsWidget() {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let isMounted = true;

    const fetchNews = async () => {
      setLoading(true);
      try {
        const { data, error } = await supabase
          .from('news')
          .select(`
            id, title, slug, excerpt, featured, featured_image_url, published_at,
            author:author_id(full_name),
            category:category_id(name)
          `)
          .eq('status', 'published')
          .or(`expires_at.is.null,expires_at.gte.${new Date().toISOString()}`)
          .order('featured', { ascending: false })
          .order('created_at', { ascending: false })
          .limit(5);

        if (!isMounted) return;
        if (error) {
          // eslint-disable-next-line no-console
          console.warn('NewsWidget fetch error:', error.message);
          setItems([]);
        } else {
          setItems(data || []);
        }
      } finally {
        if (isMounted) setLoading(false);
      }
    };

    fetchNews();

    const channel = supabase
      .channel('realtime:news_widget')
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'news' },
        () => fetchNews()
      )
      .subscribe();

    return () => {
      isMounted = false;
      supabase.removeChannel(channel);
    };
  }, []);

  if (loading) {
    return (
      <div className="glass-card rounded-lg p-6 mb-6 animate-pulse">
        <div className="flex items-center gap-2 mb-4">
          <div className="h-5 w-5 bg-gray-200 rounded" />
          <div className="h-5 w-40 bg-gray-200 rounded" />
        </div>
        <div className="space-y-3">
          {[1, 2].map((i) => (
            <div key={i} className="h-16 bg-gray-100 rounded-lg" />
          ))}
        </div>
      </div>
    );
  }

  if (items.length === 0) return null;

  const featured = items.filter((n) => n.featured);
  const regular = items.filter((n) => !n.featured);
  const displayItems = featured.length > 0 ? [...featured.slice(0, 1), ...regular.slice(0, 2)] : regular.slice(0, 3);

  return (
    <div className="glass-card rounded-lg p-6 mb-6">
      <div className="flex items-center justify-between mb-4">
        <div className="flex items-center gap-2">
          <NewspaperIcon className="w-5 h-5 text-ocean-600" />
          <h3 className="text-lg font-semibold text-gray-900">Announcements</h3>
          {featured.length > 0 && (
            <span className="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium bg-amber-100 text-amber-700">
              <StarIcon className="w-3 h-3 mr-1" />
              Featured
            </span>
          )}
        </div>
        <Link
          to="/news"
          className="text-sm text-ocean-600 hover:text-ocean-800 font-medium inline-flex items-center gap-1 transition-colors"
        >
          View all
          <ChevronRightIcon className="w-4 h-4" />
        </Link>
      </div>

      <div className="space-y-3">
        {displayItems.map((item) => (
          <Link
            to={`/news/${item.slug}`}
            key={item.id}
            className={`block p-4 rounded-lg transition-colors ${
              item.featured
                ? 'bg-amber-50 border-l-4 border-amber-400 hover:bg-amber-100'
                : 'bg-gray-50 hover:bg-gray-100'
            }`}
          >
            <div className="flex items-start gap-3">
              {item.featured_image_url && (
                <img
                  src={item.featured_image_url}
                  alt=""
                  className="w-14 h-14 rounded-lg object-cover shrink-0"
                  loading="lazy"
                />
              )}
              <div className="min-w-0 flex-1">
                <div className="flex items-center gap-2 flex-wrap mb-1">
                  {item.category?.name && (
                    <span className="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium bg-ocean-100 text-ocean-700">
                      {item.category.name}
                    </span>
                  )}
                  {item.featured && (
                    <span className="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium bg-amber-100 text-amber-700">
                      <StarIcon className="w-3 h-3 mr-1" />
                      Featured
                    </span>
                  )}
                </div>
                <h4 className="font-medium text-gray-900 text-sm truncate">
                  {item.title}
                </h4>
                {item.excerpt && (
                  <p className="text-gray-600 text-sm mt-1 line-clamp-2">{item.excerpt}</p>
                )}
                <div className="flex items-center gap-3 mt-2 text-xs text-gray-500">
                  {item.author?.full_name && (
                    <span className="inline-flex items-center gap-1">
                      <UserIcon className="w-3 h-3" />
                      {item.author.full_name}
                    </span>
                  )}
                  <span className="inline-flex items-center gap-1">
                    <ClockIcon className="w-3 h-3" />
                    {formatRelativeTime(item.published_at)}
                  </span>
                </div>
              </div>
              <ChevronRightIcon className="w-5 h-5 text-gray-400 shrink-0 mt-1" />
            </div>
          </Link>
        ))}
      </div>
    </div>
  );
}

export default memo(NewsWidget);
