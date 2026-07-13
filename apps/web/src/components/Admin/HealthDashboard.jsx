import React from 'react';
import { useHealthCheck } from '../../hooks/useHealthCheck';

export default function HealthDashboard() {
  const health = useHealthCheck(60000);

  const statusConfig = {
    ok:      { dot: 'var(--fc-success)',      soft: 'var(--fc-success-soft)',      text: 'var(--fc-success-text)' },
    degraded:{ dot: 'var(--fc-accent)',       soft: 'var(--fc-accent-soft)',       text: 'var(--fc-accent-text)' },
    error:   { dot: 'var(--fc-error)',        soft: 'var(--fc-error-soft)',        text: 'var(--fc-error-text)' },
    unknown: { dot: 'var(--fc-text-muted)',   soft: 'var(--fc-surface-soft)',       text: 'var(--fc-text-muted)' },
  };
  const cfg = statusConfig[health.status] || statusConfig.unknown;

  return (
    <div className="dashboard-v2-card">
      <div className="dashboard-v2-card-header">
        <div>
          <h3 className="dashboard-v2-card-title">System Health</h3>
          <p className="dashboard-v2-card-subtitle">
            {health.lastChecked
              ? `Last checked ${new Date(health.lastChecked).toLocaleTimeString()}`
              : 'Checking status…'}
          </p>
        </div>
      </div>
      <div className="flex items-center gap-4 px-[18px] py-4">
        <span
          className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-semibold"
          style={{ background: cfg.soft, color: cfg.text }}
        >
          <span
            className="w-2 h-2 rounded-full"
            style={{ background: cfg.dot }}
          />
          {health.status.toUpperCase()}
        </span>
        {health.latencyMs !== null && (
          <div className="text-right ml-auto">
            <div className="text-lg font-bold leading-none" style={{ color: 'var(--fc-text-heading)' }}>
              {health.latencyMs}ms
            </div>
            <div className="text-[11px]" style={{ color: 'var(--fc-text-muted)' }}>
              DB latency
            </div>
          </div>
        )}
      </div>
    </div>
  );
}

