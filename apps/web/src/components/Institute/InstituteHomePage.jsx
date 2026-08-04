/**
 * InstituteHomePage — post-login institute home page.
 *
 * Shows a package-aware module grid: only modules enabled in the institute's
 * package appear as cards. Each card links to the module's main route.
 * Also shows community stats, recent announcements, and upcoming events.
 *
 * Route: /institute-home
 * Accessible to all authenticated users within the institute.
 */

import React, { useState, useEffect, useCallback } from 'react';
import { Link } from 'react-router-dom';
import {
  UserGroupIcon,
  BriefcaseIcon,
  AcademicCapIcon,
  CalendarIcon,
  ChatBubbleLeftRightIcon,
  ChartBarIcon,
  NewspaperIcon,
  BuildingOffice2Icon,
  DocumentCheckIcon,
  ShieldCheckIcon,
  GiftIcon,
  ArrowRightIcon,
  SparklesIcon,
  BellIcon,
} from '@heroicons/react/24/outline';
import { useAuth } from '../../contexts/AuthContext';
import { useTenant } from '../../contexts/TenantContext';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { FEATURE_SECTIONS, getPackageConfig } from '../../data/instituteLandingData';

// ─── Module route mapping ───────────────────────────────────────────────────
const MODULE_ROUTES = {
  directory_enabled: { path: '/directory', label: 'View Directory' },
  jobs_enabled: { path: '/jobs', label: 'Browse Jobs' },
  mentorship_enabled: { path: '/mentorship', label: 'Find a Mentor' },
  events_enabled: { path: '/events', label: 'See Events' },
  groups_enabled: { path: '/groups', label: 'Join Groups' },
  messaging_enabled: { path: '/messaging', label: 'Open Messages' },
  news_enabled: { path: '/news', label: 'Read News' },
  companies_enabled: { path: '/companies', label: 'View Companies' },
  placements_enabled: { path: '/placement', label: 'Placement Portal' },
  outcome_evidence_center_enabled: { path: '/outcome-evidence', label: 'View Outcomes' },
  privacy_center_enabled: { path: '/privacy-center', label: 'Privacy Center' },
};

export default function InstituteHomePage() {
  const { user, profile } = useAuth();
  const { tenant, resolutionState } = useTenant();

  const [loading, setLoading] = useState(true);
  const [featureKeys, setFeatureKeys] = useState([]);
  const [stats, setStats] = useState({});
  const [recentNews, setRecentNews] = useState([]);
  const [upcomingEvents, setUpcomingEvents] = useState([]);

  // Fetch institute data: features, stats, news, events
  const fetchInstituteData = useCallback(async () => {
    if (!tenant?.id) {
      if (resolutionState !== 'resolving') setLoading(false);
      return;
    }

    try {
      setLoading(true);

      // Fetch enabled features for this tenant
      const { data: entitlements } = await supabase
        .from('tenant_entitlements')
        .select('feature_key')
        .eq('tenant_id', tenant.id)
        .eq('is_enabled', true);

      if (entitlements && entitlements.length > 0) {
        setFeatureKeys(entitlements.map((e) => e.feature_key));
      } else {
        // Fallback: show all modules
        setFeatureKeys(FEATURE_SECTIONS.map((s) => s.featureKey));
      }

      // Fetch community stats (parallel queries)
      const [alumniRes, eventsRes, jobsRes] = await Promise.allSettled([
        supabase.from('profiles').select('id', { count: 'exact', head: true }).eq('tenant_id', tenant.id),
        supabase.from('events').select('id', { count: 'exact', head: true }).eq('tenant_id', tenant.id).gte('start_date', new Date().toISOString()),
        supabase.from('jobs').select('id', { count: 'exact', head: true }).eq('tenant_id', tenant.id).eq('status', 'open'),
      ]);

      setStats({
        alumni: alumniRes.status === 'fulfilled' ? alumniRes.value.count || 0 : 0,
        upcomingEvents: eventsRes.status === 'fulfilled' ? eventsRes.value.count || 0 : 0,
        openJobs: jobsRes.status === 'fulfilled' ? jobsRes.value.count || 0 : 0,
      });

      // Fetch recent news (top 3)
      const { data: news } = await supabase
        .from('news')
        .select('id, title, excerpt, created_at, category')
        .eq('tenant_id', tenant.id)
        .order('created_at', { ascending: false })
        .limit(3);

      setRecentNews(news || []);

      // Fetch upcoming events (top 3)
      const { data: events } = await supabase
        .from('events')
        .select('id, title, start_date, location, banner_url')
        .eq('tenant_id', tenant.id)
        .gte('start_date', new Date().toISOString())
        .order('start_date', { ascending: true })
        .limit(3);

      setUpcomingEvents(events || []);

      setLoading(false);
    } catch (err) {
      logger.error('InstituteHomePage fetch failed', err);
      setLoading(false);
    }
  }, [tenant?.id, resolutionState]);

  useEffect(() => {
    fetchInstituteData();
  }, [fetchInstituteData]);

  // ─── Loading state ───
  if (loading || resolutionState === 'resolving') {
    return (
      <div className="flex items-center justify-center min-h-screen">
        <div className="text-center">
          <div className="w-12 h-12 mx-auto mb-4 rounded-full border-4 border-gray-200 border-t-teal-500 animate-spin" />
          <p className="text-gray-500">Loading your institute home…</p>
        </div>
      </div>
    );
  }

  // ─── Resolve modules to show ───
  const visibleModules = FEATURE_SECTIONS.filter((section) =>
    featureKeys.includes(section.featureKey)
  );

  const pkgConfig = getPackageConfig(tenant?.plan || 'alumni_connect');
  const primaryColor = tenant?.primary_color || pkgConfig.accentColor;
  const userName = profile?.full_name || user?.email?.split('@')[0] || 'there';

  return (
    <div className="min-h-screen bg-gray-50">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        {/* ─── Welcome banner ─── */}
        <div
          className="rounded-2xl p-8 mb-8 relative overflow-hidden"
          style={{ background: `linear-gradient(135deg, ${primaryColor} 0%, ${primaryColor}dd 100%)` }}
        >
          <div className="absolute top-0 right-0 w-64 h-64 bg-white/5 rounded-full blur-3xl -translate-y-1/2 translate-x-1/2" />
          <div className="relative">
            <div className="flex items-center gap-2 mb-2">
              <SparklesIcon className="w-5 h-5 text-white/80" />
              <span className="text-white/80 text-sm font-medium">{pkgConfig.name}</span>
            </div>
            <h1 className="text-3xl font-bold text-white mb-2">
              Welcome back, {userName}
            </h1>
            <p className="text-white/80">
              {tenant?.name || 'Your Institute'} — your community hub
            </p>
          </div>
        </div>

        {/* ─── Quick stats ─── */}
        <div className="grid grid-cols-3 gap-4 mb-8">
          <div className="bg-white rounded-xl p-5 border border-gray-100 shadow-sm">
            <div className="flex items-center gap-3">
              <div className="w-10 h-10 rounded-lg bg-violet-50 flex items-center justify-center">
                <UserGroupIcon className="w-5 h-5 text-violet-600" />
              </div>
              <div>
                <div className="text-2xl font-bold text-gray-900">{stats.alumni || 0}</div>
                <div className="text-xs text-gray-500">Community Members</div>
              </div>
            </div>
          </div>
          <div className="bg-white rounded-xl p-5 border border-gray-100 shadow-sm">
            <div className="flex items-center gap-3">
              <div className="w-10 h-10 rounded-lg bg-teal-50 flex items-center justify-center">
                <BriefcaseIcon className="w-5 h-5 text-teal-600" />
              </div>
              <div>
                <div className="text-2xl font-bold text-gray-900">{stats.openJobs || 0}</div>
                <div className="text-xs text-gray-500">Open Jobs</div>
              </div>
            </div>
          </div>
          <div className="bg-white rounded-xl p-5 border border-gray-100 shadow-sm">
            <div className="flex items-center gap-3">
              <div className="w-10 h-10 rounded-lg bg-emerald-50 flex items-center justify-center">
                <CalendarIcon className="w-5 h-5 text-emerald-600" />
              </div>
              <div>
                <div className="text-2xl font-bold text-gray-900">{stats.upcomingEvents || 0}</div>
                <div className="text-xs text-gray-500">Upcoming Events</div>
              </div>
            </div>
          </div>
        </div>

        {/* ─── Module grid ─── */}
        <h2 className="text-lg font-bold text-gray-900 mb-4">Your Modules</h2>
        <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-4 mb-8">
          {visibleModules.map((module) => {
            const Icon = module.icon;
            const route = MODULE_ROUTES[module.featureKey];
            return (
              <Link
                key={module.featureKey}
                to={route?.path || '#'}
                className="group bg-white rounded-xl p-5 border border-gray-100 shadow-sm hover:shadow-md hover:border-gray-200 transition-all"
              >
                <div className="flex items-start justify-between mb-3">
                  <div className={`w-12 h-12 rounded-xl bg-gradient-to-br ${module.gradient} flex items-center justify-center`}>
                    <Icon className="w-6 h-6 text-white" />
                  </div>
                  <ArrowRightIcon className="w-5 h-5 text-gray-300 group-hover:text-gray-600 group-hover:translate-x-1 transition-all" />
                </div>
                <h3 className="font-bold text-gray-900 mb-1">{module.title}</h3>
                <p className="text-sm text-gray-500 line-clamp-2">{module.description}</p>
                <p className="mt-3 text-xs font-semibold text-teal-600">{route?.label || 'Open'}</p>
              </Link>
            );
          })}
        </div>

        {/* ─── Two-column: News + Events ─── */}
        <div className="grid lg:grid-cols-2 gap-6">
          {/* Recent news */}
          <div className="bg-white rounded-xl p-6 border border-gray-100 shadow-sm">
            <div className="flex items-center justify-between mb-4">
              <h2 className="font-bold text-gray-900">Recent News</h2>
              <Link to="/news" className="text-sm font-semibold text-teal-600 hover:text-teal-700">
                View all →
              </Link>
            </div>
            {recentNews.length > 0 ? (
              <div className="space-y-4">
                {recentNews.map((item) => (
                  <Link key={item.id} to={`/news/${item.id}`} className="block group">
                    <div className="font-semibold text-gray-900 group-hover:text-teal-700 text-sm">{item.title}</div>
                    {item.excerpt && <div className="text-sm text-gray-500 mt-1 line-clamp-2">{item.excerpt}</div>}
                    <div className="text-xs text-gray-400 mt-1">{new Date(item.created_at).toLocaleDateString('en-IN')}</div>
                  </Link>
                ))}
              </div>
            ) : (
              <p className="text-sm text-gray-400">No news yet. Check back soon for updates.</p>
            )}
          </div>

          {/* Upcoming events */}
          <div className="bg-white rounded-xl p-6 border border-gray-100 shadow-sm">
            <div className="flex items-center justify-between mb-4">
              <h2 className="font-bold text-gray-900">Upcoming Events</h2>
              <Link to="/events" className="text-sm font-semibold text-teal-600 hover:text-teal-700">
                View all →
              </Link>
            </div>
            {upcomingEvents.length > 0 ? (
              <div className="space-y-4">
                {upcomingEvents.map((event) => (
                  <Link key={event.id} to={`/events/${event.id}`} className="block group">
                    <div className="font-semibold text-gray-900 group-hover:text-teal-700 text-sm">{event.title}</div>
                    <div className="text-sm text-gray-500 mt-1">
                      {new Date(event.start_date).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' })}
                      {event.location && ` · ${event.location}`}
                    </div>
                  </Link>
                ))}
              </div>
            ) : (
              <p className="text-sm text-gray-400">No upcoming events. Check back soon.</p>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
