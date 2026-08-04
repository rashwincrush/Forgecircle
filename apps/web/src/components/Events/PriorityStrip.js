import React, { useMemo, useRef } from 'react';
import { Link } from 'react-router-dom';
import ImageWithFallback from '../common/ImageWithFallback';
import { parseISO, format } from 'date-fns';

function statusFromDates(startISO, endISO) {
  const now = new Date();
  const start = new Date(startISO);
  const end = new Date(endISO || startISO);
  if (now < start) return 'Upcoming';
  if (now > end) return 'Closed';
  return 'Ongoing';
}

const statusChipClass = (status) => {
  switch (status) {
    case 'Ongoing': return 'bg-green-100 text-green-700';
    case 'Upcoming': return 'bg-blue-100 text-blue-700';
    case 'Closed': return 'bg-slate-100 text-slate-500';
    default: return 'bg-ocean-100 text-ocean-700';
  }
};

export default function PriorityStrip({ events = [], loading = false }) {
  const trackRef = useRef(null);
  const hasEvents = (events || []).length > 0;

  const content = useMemo(() => {
    if (loading) {
      return (
        <div className="flex gap-4 overflow-x-auto pb-1">
          {Array.from({ length: 8 }).map((_, i) => (
            <div key={i} className="min-w-[240px] rounded-2xl overflow-hidden border border-slate-200 bg-white">
              <div className="h-[120px] bg-slate-200 animate-pulse" />
              <div className="p-4 space-y-2">
                <div className="h-4 w-3/5 bg-slate-200 rounded animate-pulse" />
                <div className="h-3 w-2/5 bg-slate-200 rounded animate-pulse" />
              </div>
            </div>
          ))}
        </div>
      );
    }
    if (!hasEvents) return null;

    return (
      <div className="relative">
        <div
          ref={trackRef}
          className="flex gap-4 overflow-x-auto scroll-smooth pb-1"
        >
          {events.slice(0, 8).map(ev => (
            <div
              key={ev.id}
              className="min-w-[200px] sm:min-w-[240px] md:min-w-[260px] flex-none rounded-2xl overflow-hidden border border-slate-200 bg-white hover:shadow-md transition-shadow"
            >
              <Link to={`/events/${ev.id}`} className="block">
                <div className="h-[120px] sm:h-[140px]">
                  <ImageWithFallback
                    src={ev.featured_image_url}
                    alt={ev.title}
                    className="w-full h-full"
                    placeholderSrc="/event-placeholder.svg"
                    emptyMessage="Event image to be uploaded"
                  />
                </div>
                <div className="p-4">
                  <div className="flex justify-between items-center mb-2">
                    <span className="inline-flex items-center rounded-full bg-slate-100 px-2 py-0.5 text-xs font-medium text-slate-700">
                      Priority
                    </span>
                    <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium ${statusChipClass(statusFromDates(ev.start_date, ev.end_date))}`}>
                      {statusFromDates(ev.start_date, ev.end_date)}
                    </span>
                  </div>
                  <p className="text-xs text-slate-500 mb-1">
                    {format(parseISO(ev.start_date), 'MMM d, yyyy')}
                  </p>
                  <p className="text-sm font-semibold text-slate-900 truncate" title={ev.title}>
                    {ev.title}
                  </p>
                </div>
              </Link>
            </div>
          ))}
        </div>
        {/* Desktop scroll arrows */}
        <div className="hidden md:flex absolute inset-0 pointer-events-none items-center justify-between">
          <button
            className="pointer-events-auto -ml-1 rounded-full bg-white p-1.5 shadow-md hover:bg-slate-50"
            onClick={() => { if (trackRef.current) trackRef.current.scrollLeft -= 280; }}
            aria-label="Scroll left"
          >
            <svg className="w-4 h-4 text-slate-600" fill="none" viewBox="0 0 24 24" stroke="currentColor"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M15 19l-7-7 7-7" /></svg>
          </button>
          <button
            className="pointer-events-auto -mr-1 rounded-full bg-white p-1.5 shadow-md hover:bg-slate-50"
            onClick={() => { if (trackRef.current) trackRef.current.scrollLeft += 280; }}
            aria-label="Scroll right"
          >
            <svg className="w-4 h-4 text-slate-600" fill="none" viewBox="0 0 24 24" stroke="currentColor"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M9 5l7 7-7 7" /></svg>
          </button>
        </div>
      </div>
    );
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [events, loading]); // intentionally omitting hasEvents — derived from events

  if (!loading && !hasEvents) return null;

  return (
    <div className="mb-6">
      <p className="block mb-2 text-xs font-semibold uppercase tracking-wider text-slate-500">
        Priority
      </p>
      {content}
    </div>
  );
}
