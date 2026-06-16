import React, { useState, useEffect, useCallback } from 'react';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import toast from 'react-hot-toast';
import logger from '../../utils/logger';
import { Cog6ToothIcon, XMarkIcon } from '@heroicons/react/24/outline';

const DEFAULT_WIDGETS = [
  { id: 'stats', label: 'Stats Cards', visible: true },
  { id: 'pendingUsers', label: 'Pending Users', visible: true },
  { id: 'chart', label: 'Registration Chart', visible: true },
  { id: 'pendingJobs', label: 'Pending Jobs', visible: true },
  { id: 'pendingEvents', label: 'Pending Events', visible: true },
  { id: 'recentActivity', label: 'Recent Activity', visible: true },
  { id: 'news', label: 'News Widget', visible: true },
];

export default function DashboardPreferences({ onChange, triggerClassName }) {
  const { user } = useAuth();
  const [open, setOpen] = useState(false);
  const [widgets, setWidgets] = useState(DEFAULT_WIDGETS);
  const [loading, setLoading] = useState(false);

  const loadPreferences = useCallback(async () => {
    if (!user?.id) return;
    try {
      const { data, error } = await supabase
        .from('dashboard_preferences')
        .select('layout_json')
        .eq('user_id', user.id)
        .single();
      if (error && error.code !== 'PGRST116') {
        logger.warn('Dashboard preferences load failed:', error.message);
        return;
      }
      if (data?.layout_json?.widgets) {
        const saved = data.layout_json.widgets;
        setWidgets(prev =>
          prev.map(w => {
            const found = saved.find(s => s.id === w.id);
            return found ? { ...w, visible: found.visible } : w;
          })
        );
      }
    } catch (e) {
      logger.error('Dashboard preferences error:', e);
    }
  }, [user?.id]);

  useEffect(() => {
    loadPreferences();
  }, [loadPreferences]);

  const savePreferences = async (nextWidgets) => {
    if (!user?.id) return;
    setLoading(true);
    try {
      const { error } = await supabase
        .from('dashboard_preferences')
        .upsert({
          user_id: user.id,
          layout_json: { widgets: nextWidgets.map(({ id, visible }) => ({ id, visible })) },
        }, { onConflict: 'user_id' });
      if (error) throw error;
      toast.success('Dashboard layout saved');
    } catch (err) {
      toast.error('Failed to save preferences');
      logger.error('Dashboard preferences save error:', err);
    } finally {
      setLoading(false);
    }
  };

  const toggleWidget = (id) => {
    const next = widgets.map(w => (w.id === id ? { ...w, visible: !w.visible } : w));
    setWidgets(next);
    savePreferences(next);
    onChange?.(next);
  };

  return (
    <div className="relative">
      <button
        onClick={() => setOpen(v => !v)}
        className={triggerClassName || 'inline-flex items-center gap-2 px-3 py-1.5 text-sm font-medium text-gray-600 hover:text-gray-900 bg-gray-50 hover:bg-gray-100 rounded-lg transition-colors'}
        aria-label="Dashboard preferences"
        aria-expanded={open}
      >
        <Cog6ToothIcon className="w-4 h-4" />
        Customize
      </button>

      {open && (
        <div className="absolute right-0 mt-2 w-64 bg-white rounded-xl shadow-lg border border-gray-200 z-50 p-4">
          <div className="flex items-center justify-between mb-3">
            <h3 className="text-sm font-semibold text-gray-900">Dashboard Layout</h3>
            <button
              onClick={() => setOpen(false)}
              className="text-gray-400 hover:text-gray-600"
              aria-label="Close preferences"
            >
              <XMarkIcon className="w-4 h-4" />
            </button>
          </div>
          <div className="space-y-2">
            {widgets.map(w => (
              <label
                key={w.id}
                className="flex items-center gap-3 p-2 rounded-lg hover:bg-gray-50 cursor-pointer"
              >
                <input
                  type="checkbox"
                  checked={w.visible}
                  onChange={() => toggleWidget(w.id)}
                  className="w-4 h-4 text-ocean-600 border-gray-300 rounded focus:ring-ocean-500"
                />
                <span className="text-sm text-gray-700">{w.label}</span>
              </label>
            ))}
          </div>
          {loading && <p className="text-xs text-gray-400 mt-2">Saving…</p>}
        </div>
      )}
    </div>
  );
}
