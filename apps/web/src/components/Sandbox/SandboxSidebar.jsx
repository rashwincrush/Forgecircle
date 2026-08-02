/**
 * SandboxSidebar — Left sidebar for the sandbox shell.
 *
 * Shows active features (clickable) and locked "Crown Jewels" (greyed out).
 * The available features change based on the active role.
 */

import React from 'react';
import { useTranslation } from 'react-i18next';

const ALL_FEATURES = [
  { key: 'dashboard', labelKey: 'nav.dashboard', icon: '📊', roles: ['institute_owner', 'alumni_coordinator'] },
  { key: 'directory', labelKey: 'nav.directory', icon: '🎓', roles: ['institute_owner', 'alumni_coordinator', 'alumni'] },
  { key: 'events', labelKey: 'nav.events', icon: '📅', roles: ['institute_owner', 'alumni_coordinator', 'alumni', 'student'] },
  { key: 'jobs', labelKey: 'nav.jobs', icon: '💼', roles: ['institute_owner', 'alumni_coordinator', 'faculty', 'alumni', 'student'] },
  { key: 'mentorship', labelKey: 'nav.mentorship', icon: '🤝', roles: ['institute_owner', 'alumni_coordinator', 'faculty', 'alumni', 'student'] },
  { key: 'news', labelKey: 'News', icon: '📰', roles: ['institute_owner', 'alumni_coordinator', 'alumni', 'student'] },
  { key: 'export', labelKey: 'Data Export', icon: '📥', roles: ['institute_owner', 'alumni_coordinator'] },
];

const CROWN_JEWELS = [
  { key: 'analytics', label: 'Advanced Analytics', icon: '📈' },
  { key: 'bulk_email', label: 'Bulk Email Campaigns', icon: '📧' },
  { key: 'branding', label: 'Custom Branding', icon: '🎨' },
  { key: 'api_keys', label: 'API Keys & Webhooks', icon: '🔑' },
  { key: 'multi_campus', label: 'Multi-campus Management', icon: '🏛️' },
];

export default function SandboxSidebar({ activeFeature, onSelectFeature, activeRole }) {
  const { t } = useTranslation();

  const visibleFeatures = ALL_FEATURES.filter((f) => f.roles.includes(activeRole));

  return (
    <aside className="w-56 bg-white border-r border-gray-200 flex flex-col flex-shrink-0 overflow-y-auto">
      {/* Active Features */}
      <div className="p-3">
        <p className="text-xs font-semibold text-gray-400 uppercase tracking-wide mb-2 px-2">
          {t('common.explore') || 'Explore'}
        </p>
        <nav className="space-y-1">
          {visibleFeatures.map((feature) => (
            <button
              key={feature.key}
              onClick={() => onSelectFeature(feature.key)}
              className={`w-full flex items-center gap-3 rounded-lg px-3 py-2 text-sm font-medium transition-colors ${
                activeFeature === feature.key
                  ? 'bg-blue-50 text-blue-700'
                  : 'text-gray-700 hover:bg-gray-50'
              }`}
            >
              <span className="text-lg">{feature.icon}</span>
              <span>{t(feature.labelKey) || feature.labelKey}</span>
            </button>
          ))}
        </nav>
      </div>

      {/* Crown Jewels (Locked) */}
      <div className="p-3 border-t border-gray-100">
        <p className="text-xs font-semibold text-gray-400 uppercase tracking-wide mb-2 px-2">
          Crown Jewels
        </p>
        <nav className="space-y-1">
          {CROWN_JEWELS.map((jewel) => (
            <div
              key={jewel.key}
              className="flex items-center gap-3 rounded-lg px-3 py-2 text-sm font-medium text-gray-400 cursor-not-allowed"
              title="Available in paid plans"
            >
              <span className="text-lg opacity-50">{jewel.icon}</span>
              <span className="opacity-70">{jewel.label}</span>
              <span className="ml-auto text-xs">🔒</span>
            </div>
          ))}
        </nav>
        <p className="text-xs text-gray-400 mt-2 px-2">
          Available in paid plans
        </p>
      </div>
    </aside>
  );
}
