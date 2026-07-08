import React from 'react';
import { useHealthCheck } from '../../hooks/useHealthCheck';

export default function HealthDashboard() {
  const health = useHealthCheck(60000);

  const statusColor = {
    ok: 'bg-green-100 text-green-800',
    degraded: 'bg-yellow-100 text-yellow-800',
    error: 'bg-red-100 text-red-800',
    unknown: 'bg-gray-100 text-gray-800',
  }[health.status] || 'bg-gray-100 text-gray-800';

  return (
    <div className="bg-white rounded-lg border border-gray-200 p-4">
      <h3 className="text-sm font-semibold text-gray-700 mb-3">System Health</h3>
      <div className="flex items-center gap-3">
        <span className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium ${statusColor}`}>
          {health.status.toUpperCase()}
        </span>
        {health.latencyMs !== null && (
          <span className="text-xs text-gray-500">DB: {health.latencyMs}ms</span>
        )}
        {health.lastChecked && (
          <span className="text-xs text-gray-400">
            Checked: {new Date(health.lastChecked).toLocaleTimeString()}
          </span>
        )}
      </div>
    </div>
  );
}

