import { useEffect, useState, memo } from "react";
import { Link } from "react-router-dom";
import {
  NewspaperIcon,
  StarIcon,
  UserIcon,
  ClockIcon,
  ChevronRightIcon,
} from '@heroicons/react/24/outline';
import { fetchWidgetNews, subscribeToNewsChanges, unsubscribeFromNewsChanges } from '../../api/news';
import ShimmerImage from '../../components/ui/ShimmerImage';
import { getCategoryStyle, formatRelativeTime } from '../../lib/newsUI';
import { cn } from '../../lib/utils';

function NewsWidget() {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let isMounted = true;

    const fetchNews = async () => {
      setLoading(true);
      try {
        const data = await fetchWidgetNews(5);
        if (!isMounted) return;
        setItems(data);
      } catch (err) {
        // eslint-disable-next-line no-console
        console.warn('NewsWidget fetch error:', err.message);
        if (isMounted) setItems([]);
      } finally {
        if (isMounted) setLoading(false);
      }
    };

    fetchNews();

    const channel = subscribeToNewsChanges(() => fetchNews());

    return () => {
      isMounted = false;
      unsubscribeFromNewsChanges(channel);
    };
  }, []);

  if (loading) {
    return (
      <div className="bg-white rounded-2xl border border-gray-100 p-6 mb-6 shadow-sm animate-pulse">
        <div className="flex items-center gap-2 mb-5">
          <div className="h-5 w-5 bg-gray-200 rounded" />
          <div className="h-5 w-40 bg-gray-200 rounded" />
        </div>
        <div className="space-y-3">
          {[1, 2].map((i) => (
            <div key={i} className="h-20 bg-gray-100 rounded-xl" />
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
    <div className="bg-white rounded-2xl border border-gray-100 p-6 mb-6 shadow-sm">
      <div className="flex items-center justify-between mb-5">
        <div className="flex items-center gap-2">
          <div className="w-8 h-8 rounded-lg bg-ocean-100 flex items-center justify-center">
            <NewspaperIcon className="w-4 h-4 text-ocean-600" />
          </div>
          <h3 className="text-lg font-bold text-gray-900 font-serif">Announcements</h3>
          {featured.length > 0 && (
            <span className="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-bold bg-amber-100 text-amber-700">
              <StarIcon className="w-3 h-3 mr-1" />
              Featured
            </span>
          )}
        </div>
        <Link
          to="/news"
          className="text-sm text-ocean-600 hover:text-ocean-800 font-semibold inline-flex items-center gap-1 transition-colors"
        >
          View all
          <ChevronRightIcon className="w-4 h-4" />
        </Link>
      </div>

      <div className="space-y-3">
        {displayItems.map((item) => {
          const catStyle = getCategoryStyle(item.category?.name);
          return (
            <Link
              to={`/news/${item.slug}`}
              key={item.id}
              className={cn(
                'group block p-4 rounded-xl transition-all border',
                item.featured
                  ? 'bg-amber-50/50 border-amber-100 hover:border-amber-200 hover:bg-amber-50'
                  : 'bg-gray-50/50 border-transparent hover:border-gray-200 hover:bg-white hover:shadow-sm'
              )}
            >
              <div className="flex items-start gap-3">
                {item.featured_image_url && (
                  <ShimmerImage
                    src={item.featured_image_url}
                    alt={`${item.title} featured thumbnail`}
                    containerClassName="w-14 h-14 rounded-xl shrink-0 ring-1 ring-white shadow-sm"
                    className="rounded-xl"
                    loading="lazy"
                  />
                )}
                <div className="min-w-0 flex-1">
                  <div className="flex items-center gap-2 flex-wrap mb-1">
                    {item.category?.name && (
                      <span className={cn(
                        'inline-flex items-center px-2 py-0.5 rounded-md text-[11px] font-bold uppercase tracking-wide',
                        catStyle.bg,
                        catStyle.text
                      )}>
                        {item.category.name}
                      </span>
                    )}
                    {item.featured && (
                      <span className="inline-flex items-center px-2 py-0.5 rounded-md text-[11px] font-bold uppercase tracking-wide bg-amber-100 text-amber-700">
                        <StarIcon className="w-3 h-3 mr-1" />
                        Featured
                      </span>
                    )}
                  </div>
                  <h4 className="font-semibold text-gray-900 text-sm leading-snug line-clamp-2 group-hover:text-ocean-700 transition-colors">
                    {item.title}
                  </h4>
                  {item.excerpt && (
                    <p className="text-gray-500 text-sm mt-1 line-clamp-2 leading-snug">{item.excerpt}</p>
                  )}
                  <div className="flex items-center gap-3 mt-2 text-[11px] text-gray-400 font-medium">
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
                <ChevronRightIcon className="w-5 h-5 text-gray-300 shrink-0 mt-1 group-hover:text-ocean-500 transition-colors" />
              </div>
            </Link>
          );
        })}
      </div>
    </div>
  );
}

export default memo(NewsWidget);
