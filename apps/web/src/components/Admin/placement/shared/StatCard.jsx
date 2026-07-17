import React from 'react';

export default function StatCard({ label, value, icon, trend, className }) {
  return (
    <div className={`bg-gradient-to-br from-[var(--fc-surface)] to-[var(--fc-surface-soft)] rounded-lg border border-[var(--fc-border)] p-4 shadow-sm hover:shadow-md transition-shadow ${className || ''}`}>
      <div className="flex items-start justify-between">
        <div>
          <p className="text-xs font-medium text-gray-500 uppercase tracking-wider">{label}</p>
          <p className="text-2xl font-bold text-gray-900 mt-1">{value ?? 0}</p>
          {trend && (
            <p className={`text-xs mt-1 ${trend.positive ? 'text-green-600' : 'text-gray-500'}`}>
              {trend.label}
            </p>
          )}
        </div>
        {icon && <div className="text-ocean-500 opacity-80">{icon}</div>}
      </div>
    </div>
  );
}
