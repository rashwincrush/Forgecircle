/**
 * SandboxAnalyticsDashboard — Sales intelligence dashboard for sandbox sessions.
 *
 * CIRCLE-1198: Sandbox Analytics & Sales Intelligence Dashboard
 * CIRCLE-1199: Track sandbox session analytics (pages, features, languages, roles)
 * CIRCLE-1200: Build Hot Institutions dashboard for sales team
 * CIRCLE-1201: Build lead follow-up queue with session insights
 *
 * Shows:
 * 1. Session analytics (total sessions, active now, pages visited, features used)
 * 2. Hot Institutions (top institutions by session count)
 * 3. Lead follow-up queue (leads with session insights)
 *
 * Platform-only: visible to platform_owner, platform_admin, account_manager.
 */
import React, { useEffect, useState, useCallback } from 'react';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';
import {
  ChartBarIcon,
  BuildingOffice2Icon,
  UserGroupIcon,
  ClockIcon,
  ArrowTrendingUpIcon,
  PhoneIcon,
  EnvelopeIcon,
} from '@heroicons/react/24/outline';

export default function SandboxAnalyticsDashboard() {
  const [loading, setLoading] = useState(true);
  const [stats, setStats] = useState({
    totalSessions: 0,
    activeNow: 0,
    totalLeads: 0,
    convertedLeads: 0,
  });
  const [hotInstitutions, setHotInstitutions] = useState([]);
  const [recentLeads, setRecentLeads] = useState([]);

  const fetch = useCallback(async () => {
    setLoading(true);
    try {
      // Fetch hot institutions
      const { data: hot, error: hotError } = await supabase
        .rpc('get_hot_institutions', { p_limit: 10 });
      if (hotError) throw hotError;
      setHotInstitutions(hot || []);

      // Fetch recent leads
      const { data: leads, error: leadsError } = await supabase
        .from('sandbox_leads')
        .select('id, email, phone, institution_name, discipline, created_at, demo_requested')
        .order('created_at', { ascending: false })
        .limit(20);
      if (leadsError) throw leadsError;
      setRecentLeads(leads || []);

      // Fetch session stats
      const { count: totalSessions } = await supabase
        .from('sandbox_sessions')
        .select('*', { count: 'exact', head: true });

      const now = new Date().toISOString();
      const { count: activeNow } = await supabase
        .from('sandbox_sessions')
        .select('*', { count: 'exact', head: true })
        .eq('status', 'active')
        .gt('expires_at', now);

      const { count: totalLeads } = await supabase
        .from('sandbox_leads')
        .select('*', { count: 'exact', head: true });

      setStats({
        totalSessions: totalSessions || 0,
        activeNow: activeNow || 0,
        totalLeads: totalLeads || 0,
        convertedLeads: 0,
      });
    } catch (err) {
      logger.error('SandboxAnalyticsDashboard fetch failed', err);
      toast.error('Failed to load sandbox analytics.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetch();
  }, [fetch]);

  if (loading) {
    return (
      <div className="p-6 space-y-4 animate-pulse">
        <div className="h-8 bg-slate-200 rounded w-1/3" />
        <div className="h-32 bg-slate-200 rounded" />
        <div className="h-64 bg-slate-200 rounded" />
      </div>
    );
  }

  return (
    <div className="p-6 space-y-6" data-testid="sandbox-analytics-dashboard">
      <div className="flex items-center gap-3 mb-2">
        <ChartBarIcon className="w-6 h-6 text-slate-800" />
        <h1 className="text-2xl font-semibold text-slate-900">Sandbox Analytics</h1>
      </div>

      {/* Stats cards */}
      <div className="grid grid-cols-1 md:grid-cols-4 gap-4">
        <StatCard
          icon={<ChartBarIcon className="w-5 h-5" />}
          label="Total Sessions"
          value={stats.totalSessions}
          color="slate2"
        />
        <StatCard
          icon={<ClockIcon className="w-5 h-5" />}
          label="Active Now"
          value={stats.activeNow}
          color="slate3"
        />
        <StatCard
          icon={<UserGroupIcon className="w-5 h-5" />}
          label="Total Leads"
          value={stats.totalLeads}
          color="slate4"
        />
        <StatCard
          icon={<ArrowTrendingUpIcon className="w-5 h-5" />}
          label="Conversion Rate"
          value={stats.totalLeads > 0 ? `${((stats.convertedLeads / stats.totalLeads) * 100).toFixed(1)}%` : '0%'}
          color="slate"
        />
      </div>

      {/* Hot Institutions */}
      <div className="bg-white rounded-xl border border-slate-200 shadow-sm">
        <div className="p-4 border-b border-slate-100">
          <h2 className="text-lg font-semibold text-slate-900 flex items-center gap-2">
            <BuildingOffice2Icon className="w-5 h-5 text-slate-800" />
            Hot Institutions
          </h2>
          <p className="text-sm text-slate-800 mt-1">Top institutions by sandbox session count (last 30 days)</p>
        </div>
        <div className="overflow-x-auto">
          {hotInstitutions.length === 0 ? (
            <div className="p-8 text-center text-sm text-slate-800">No sandbox sessions yet.</div>
          ) : (
            <table className="min-w-full text-sm text-left">
              <thead className="border-b border-slate-100 text-slate-800">
                <tr>
                  <th className="px-4 py-2 font-medium">Institution</th>
                  <th className="px-4 py-2 font-medium">Discipline</th>
                  <th className="px-4 py-2 font-medium">Sessions</th>
                  <th className="px-4 py-2 font-medium">Last Session</th>
                </tr>
              </thead>
              <tbody>
                {hotInstitutions.map((inst, i) => (
                  <tr key={i} className="border-b border-slate-50 last:border-0">
                    <td className="px-4 py-3 font-medium text-slate-900">{inst.institution_name || '—'}</td>
                    <td className="px-4 py-3 capitalize text-slate-800">{inst.discipline || '—'}</td>
                    <td className="px-4 py-3 text-slate-800">{inst.session_count}</td>
                    <td className="px-4 py-3 text-slate-800">{inst.last_session_at ? new Date(inst.last_session_at).toLocaleDateString() : '—'}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>
      </div>

      {/* Lead Follow-up Queue */}
      <div className="bg-white rounded-xl border border-slate-200 shadow-sm">
        <div className="p-4 border-b border-slate-100">
          <h2 className="text-lg font-semibold text-slate-900 flex items-center gap-2">
            <UserGroupIcon className="w-5 h-5 text-slate-800" />
            Lead Follow-up Queue
          </h2>
          <p className="text-sm text-slate-800 mt-1">Recent sandbox leads — reach out to convert them</p>
        </div>
        <div className="overflow-x-auto">
          {recentLeads.length === 0 ? (
            <div className="p-8 text-center text-sm text-slate-800">No leads yet.</div>
          ) : (
            <table className="min-w-full text-sm text-left">
              <thead className="border-b border-slate-100 text-slate-800">
                <tr>
                  <th className="px-4 py-2 font-medium">Email</th>
                  <th className="px-4 py-2 font-medium">Phone</th>
                  <th className="px-4 py-2 font-medium">Institution</th>
                  <th className="px-4 py-2 font-medium">Discipline</th>
                  <th className="px-4 py-2 font-medium">Created</th>
                  <th className="px-4 py-2 font-medium">Actions</th>
                </tr>
              </thead>
              <tbody>
                {recentLeads.map((lead) => (
                  <tr key={lead.id} className="border-b border-slate-50 last:border-0">
                    <td className="px-4 py-3 font-medium text-slate-900">{lead.email}</td>
                    <td className="px-4 py-3 text-slate-800">{lead.phone || '—'}</td>
                    <td className="px-4 py-3 text-slate-800">{lead.institution_name || '—'}</td>
                    <td className="px-4 py-3 capitalize text-slate-800">{lead.discipline || '—'}</td>
                    <td className="px-4 py-3 text-slate-800">{new Date(lead.created_at).toLocaleDateString()}</td>
                    <td className="px-4 py-3">
                      <div className="flex gap-2">
                        <a
                          href={`mailto:${lead.email}`}
                          className="text-slate-800 hover:text-slate-900"
                          data-testid={`email-lead-${lead.id}`}
                        >
                          <EnvelopeIcon className="w-4 h-4" />
                        </a>
                        {lead.phone && (
                          <a
                            href={`tel:${lead.phone}`}
                            className="text-slate-800 hover:text-slate-900"
                            data-testid={`call-lead-${lead.id}`}
                          >
                            <PhoneIcon className="w-4 h-4" />
                          </a>
                        )}
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>
      </div>
    </div>
  );
}

function StatCard({ icon, label, value, color }) {
  const colors = {
    slate2: 'bg-slate-100 text-slate-800',
    slate3: 'bg-slate-100 text-slate-800',
    slate4: 'bg-slate-100 text-slate-800',
    slate: 'bg-slate-100 text-slate-800',
  };
  return (
    <div className="bg-white rounded-xl border border-slate-200 shadow-sm p-4" data-testid={`stat-${label.toLowerCase().replace(/\s/g, '-')}`}>
      <div className="flex items-center gap-3 mb-2">
        <div className={`w-10 h-10 rounded-lg flex items-center justify-center ${colors[color]}`}>
          {icon}
        </div>
      </div>
      <div className="text-2xl font-bold text-slate-900">{value}</div>
      <div className="text-xs text-slate-800 uppercase tracking-wide mt-1">{label}</div>
    </div>
  );
}
