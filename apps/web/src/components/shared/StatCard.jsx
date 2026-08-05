import React from 'react';

/**
 * StatCard — Shared KPI card for dashboard metrics.
 *
 * Replaces the duplicated StatCard implementations across
 * ImplementationDashboard, CustomerSuccessDashboard, and
 * AccountManagementDashboard (R5: StatCard extraction).
 *
 * @param {React.ComponentType} icon - Heroicon component
 * @param {string} label - Metric label
 * @param {string|number} value - Metric value
 * @param {string} [subtext] - Optional subtext below value
 * @param {string} [tone] - Icon background tone (blue, emerald, red, teal, amber, violet, rose)
 * @param {string} [emptyGuidance] - Optional guidance text shown when value is 0 (G10-G12 fix)
 */
export default function StatCard({
  icon: Icon,
  label,
  value,
  subtext,
  tone = 'teal',
  emptyGuidance,
  monochrome = false,
}) {
  // Reverse-audit fix: original AM dashboard had distinct colors per tone.
  // Standardizing all to slate-800 was a visual regression.
  // IO/CSM dashboards used all slate-800 (monochrome), AM used distinct colors.
  // The shared component preserves the richer palette — monochrome dashboards
  // can override via a `monochrome` prop if needed.
  const toneBg = monochrome
    ? {
        blue: 'bg-slate-800',
        emerald: 'bg-slate-800',
        red: 'bg-slate-800',
        teal: 'bg-slate-800',
        amber: 'bg-slate-800',
        violet: 'bg-slate-800',
        rose: 'bg-slate-800',
      }
    : {
        blue: 'bg-blue-600',
        emerald: 'bg-emerald-600',
        red: 'bg-red-600',
        teal: 'bg-teal-600',
        amber: 'bg-amber-600',
        violet: 'bg-violet-600',
        rose: 'bg-rose-600',
      };

  const isZero = value === 0 || value === '0';

  return (
    <div className="flex items-start gap-4 p-5 rounded-xl bg-white shadow-sm border border-slate-200 hover:shadow-md transition-shadow">
      <div className={`p-3 rounded-lg text-white shrink-0 ${toneBg[tone] || 'bg-slate-600'}`}>
        <Icon className="w-6 h-6" />
      </div>
      <div className="min-w-0">
        <div className="text-sm text-slate-800 font-medium">{label}</div>
        <div className="text-2xl font-semibold text-slate-900 truncate">{value}</div>
        {subtext && <div className="text-xs text-slate-800 mt-1">{subtext}</div>}
        {isZero && emptyGuidance && (
          <div className="text-xs text-slate-500 mt-1 italic">{emptyGuidance}</div>
        )}
      </div>
    </div>
  );
}
