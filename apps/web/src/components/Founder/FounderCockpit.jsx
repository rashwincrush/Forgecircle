/**
 * FounderCockpit.jsx — Founder QA Cockpit for ForgeCircle.
 *
 * One page, one login, eagle view. Lets the founder:
 * 1. Switch between test personas (real session swap, real RLS)
 * 2. See system dashboard panels (feature flags, packages, email, etc.)
 * 3. View live activity feed across role switches
 * 4. View email outbox (recent emails sent by the system)
 * 5. View notification channel status
 *
 * ACCESS: super_admin only (hard gate in component + route)
 *
 * ARCHITECTURE:
 * - Persona switcher reads from personas.config.js
 * - System panels link to existing admin consoles (no rebuild)
 * - Activity feed from RoleplayContext
 * - Email outbox queries Supabase for recent email log entries
 * - Notification channel status from NotificationSettings categories
 */

import React, { useState, useEffect, useCallback } from 'react';
import { useNavigate } from 'react-router-dom';
import { sanitizeRichContent } from '../../utils/dompurifyConfig';
import { useAuth } from '../../contexts/AuthContext';
import { usePermissions } from '../../hooks/usePermissions';
import { getEffectiveRole } from '../../utils/roleRouting';
import { useRoleplay, ACTIVITY_TYPES } from '../../contexts/RoleplayContext';
import { SYSTEM_PANELS, UI_RECOVERY_SCREENS } from './personas.config';
import TenantManagementPanel from './TenantManagementPanel';
import ViewAsRoleSelector from '../shared/ViewAsRoleSelector';
import { supabase } from '../../utils/supabase';
import './founder-cockpit.css';

// ─── Icon helper (inline SVG to avoid dependency issues) ───────────────
const Icon = ({ name, className = '' }) => {
  const icons = {
    flag: 'M4 21V4h12l-1 5 1 5H4',
    package: 'M12 2L2 7v10l10 5 10-5V7L12 2z',
    mail: 'M4 4h16v16H4z M4 4l8 8 8-8',
    bell: 'M12 2a6 6 0 016 6v4l2 4H4l2-4V8a6 6 0 016-6z',
    palette: 'M12 2a10 10 0 100 20 2 2 0 002-2v-1a2 2 0 012-2h1a2 2 0 002-2V4a2 2 0 00-2-2H4z',
    chat: 'M4 4h16v12H7l-3 3V4z',
    users: 'M9 11a4 4 0 100-8 4 4 0 000 8z M2 20a7 7 0 0114 0 M17 11a4 4 0 100-8 M23 20a7 7 0 00-6-7',
    list: 'M4 6h16 M4 12h16 M4 18h16',
    exit: 'M9 21H5a2 2 0 01-2-2V5a2 2 0 012-2h4 M16 17l5-5-5-5 M21 12H9',
    refresh: 'M21 12a9 9 0 11-3-6.7L21 8 M21 3v5h-5',
    check: 'M5 13l4 4L19 7',
    x: 'M6 6l12 12 M6 18L18 6',
    warning: 'M12 2L2 20h20L12 2z M12 9v5 M12 17v.5',
  };
  const path = icons[name] || icons.list;
  return (
    <svg className={className} width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <path d={path} />
    </svg>
  );
};

// ─── Activity Feed Entry ───────────────────────────────────────────────
const ActivityEntry = ({ entry }) => {
  const typeColors = {
    [ACTIVITY_TYPES.ROLEPLAY_START]: 'var(--fc-success)',
    [ACTIVITY_TYPES.ROLEPLAY_EXIT]: 'var(--fc-text-muted)',
    [ACTIVITY_TYPES.ACTION]: 'var(--fc-primary)',
    [ACTIVITY_TYPES.EMAIL_SENT]: 'var(--fc-accent-text)',
    [ACTIVITY_TYPES.NOTIFICATION_TRIGGERED]: 'var(--fc-primary)',
    [ACTIVITY_TYPES.ERROR]: 'var(--fc-error)',
  };
  const color = typeColors[entry.type] || 'var(--fc-text-muted)';
  const time = new Date(entry.timestamp).toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit', second: '2-digit' });

  return (
    <div className="fc-activity-entry" style={{ borderLeftColor: color }}>
      <span className="fc-activity-time">{time}</span>
      <span className="fc-activity-type" style={{ color }}>{entry.type.replace('roleplay_', '').replace('_', ' ')}</span>
      <span className="fc-activity-message">{entry.message}</span>
    </div>
  );
};

// ─── System Panel Card ─────────────────────────────────────────────────
const SystemPanelCard = ({ panel, onNavigate }) => (
  <button
    type="button"
    onClick={() => onNavigate(panel.route)}
    className="fc-panel-card"
    data-testid={`fc-panel-${panel.id}`}
  >
    <div className="fc-panel-card-icon">
      <Icon name={panel.icon} />
    </div>
    <div className="fc-panel-card-body">
      <div className="fc-panel-card-label">{panel.label}</div>
      <div className="fc-panel-card-desc">{panel.description}</div>
    </div>
    <div className="fc-panel-card-arrow">→</div>
  </button>
);

// ─── Email Outbox ──────────────────────────────────────────────────────
const EmailOutbox = ({ limit = 20 }) => {
  const [emails, setEmails] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [expanded, setExpanded] = useState(null);

  const fetchEmails = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      // Try to fetch from email_logs table (if it exists)
      // Fallback: show empty state with guidance
      const { data, error: queryError } = await supabase
        .from('email_logs')
        .select('id, to_email, subject, template_key, status, created_at, html_body')
        .order('created_at', { ascending: false })
        .limit(limit);

      if (queryError) {
        // Table might not exist — show guidance
        setError('email_logs table not found. Emails are sent via Resend. Check Resend dashboard or create an email_logs table.');
        setEmails([]);
      } else {
        setEmails(data || []);
      }
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }, [limit]);

  useEffect(() => {
    fetchEmails();
  }, [fetchEmails]);

  return (
    <div className="fc-email-outbox">
      <div className="fc-section-header">
        <h3>Email Outbox (last {limit})</h3>
        <button type="button" onClick={fetchEmails} className="fc-refresh-btn" disabled={loading}>
          <Icon name="refresh" className={loading ? 'fc-spin' : ''} />
        </button>
      </div>

      {error && (
        <div className="fc-error-note">
          <Icon name="warning" />
          <span>{error}</span>
        </div>
      )}

      {!error && loading && <div className="fc-loading">Loading emails...</div>}

      {!error && !loading && emails.length === 0 && (
        <div className="fc-empty">No emails sent yet. Trigger an action (register, RSVP, apply) to see emails here.</div>
      )}

      {!error && !loading && emails.length > 0 && (
        <div className="fc-email-list">
          {emails.map((email) => (
            <div key={email.id} className="fc-email-item">
              <div
                className="fc-email-item-header"
                role="button"
                tabIndex={0}
                aria-expanded={expanded === email.id}
                aria-label={`Toggle email preview for ${email.to_email}`}
                onClick={() => setExpanded(expanded === email.id ? null : email.id)}
                onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); setExpanded(expanded === email.id ? null : email.id); } }}
              >
                <div className="fc-email-item-to">{email.to_email}</div>
                <div className="fc-email-item-subject">{email.subject}</div>
                <div className="fc-email-item-meta">
                  <span className="fc-email-item-template">{email.template_key || 'raw'}</span>
                  {email.status === 'sent' && <span className="fc-email-item-status fc-status-ok">✓ Sent</span>}
                  {email.status === 'failed' && <span className="fc-email-item-status fc-status-fail">✕ Failed</span>}
                  <span className="fc-email-item-time">
                    {new Date(email.created_at).toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit' })}
                  </span>
                </div>
              </div>
              {expanded === email.id && email.html_body && (
                <div className="fc-email-preview" dangerouslySetInnerHTML={{ __html: sanitizeRichContent(email.html_body) }} />
              )}
            </div>
          ))}
        </div>
      )}
    </div>
  );
};

// ─── Notification Channel Status ───────────────────────────────────────
const NotificationChannelStatus = () => {
  const channels = [
    { id: 'in-app', label: 'In-App', status: 'active', color: '#10b981' },
    { id: 'email', label: 'Email (Resend)', status: 'active', color: '#10b981' },
    { id: 'whatsapp', label: 'WhatsApp', status: 'active', color: '#10b981' },
    { id: 'whatsapp', label: 'WhatsApp', status: 'not-built', color: '#ef4444' },
    { id: 'slack', label: 'Slack', status: 'not-built', color: '#ef4444' },
  ];

  return (
    <div className="fc-notif-channels">
      <div className="fc-section-header">
        <h3>Notification Channels</h3>
      </div>
      <div className="fc-channel-list">
        {channels.map((ch) => (
          <div key={ch.id} className="fc-channel-item">
            <span className="fc-channel-dot" style={{ background: ch.color }} />
            <span className="fc-channel-label">{ch.label}</span>
            <span className="fc-channel-status" style={{ color: ch.color }}>
              {ch.status === 'active' ? '✓ Active' : ch.status === 'not-built' ? '✕ Not built' : ch.status}
            </span>
          </div>
        ))}
      </div>
    </div>
  );
};

// ─── Main Cockpit Component ────────────────────────────────────────────
const FounderCockpit = () => {
  const { getUserRole, profile, user } = useAuth();
  const { isSuperAdmin } = usePermissions();
  const { isRoleplaying, activePersona, personas, startRoleplay, exitRoleplay, switching, error, activityFeed, clearActivityFeed } = useRoleplay();
  const navigate = useNavigate();

  const currentRole = getUserRole();

  // Security: hard gate — only platform super-admin
  if (!isSuperAdmin) {
    return (
      <div className="fc-gate">
        <Icon name="warning" />
        <h2>Access Denied</h2>
        <p>Founder QA Cockpit is restricted to super_admin accounts.</p>
        <p>Current role: <strong>{currentRole || 'unknown'}</strong></p>
      </div>
    );
  }

  const handlePanelNavigate = (route) => {
    navigate(route);
  };

  const handlePersonaSwitch = async (personaId) => {
    await startRoleplay(personaId);
    // Navigate to dashboard so the persona sees their home screen
    navigate('/dashboard', { replace: true });
  };

  const currentPersonaId = activePersona?.id;

  return (
    <div className="fc-cockpit">
      {/* ─── Header ──────────────────────────────────────────────────── */}
      <div className="fc-cockpit-header">
        <div className="fc-cockpit-title">
          <h1>🎭 Founder QA Cockpit</h1>
          <p>One login. Eagle view. Test everything.</p>
        </div>
        <div className="fc-cockpit-user">
          <span className="fc-cockpit-user-label">Logged in as:</span>
          <strong>{profile?.full_name || user?.email}</strong>
          <span className="fc-cockpit-user-role">({currentRole})</span>
        </div>
      </div>

      {error && (
        <div className="fc-error-banner">
          <Icon name="warning" />
          <span>{error}</span>
        </div>
      )}

      {/* ─── Persona Switcher ───────────────────────────────────────── */}
      <div className="fc-section">
        <div className="fc-section-header">
          <h2>Persona Switcher</h2>
          {isRoleplaying && (
            <span className="fc-roleplay-active">
              Currently roleplaying as <strong style={{ color: activePersona.color }}>{activePersona.label}</strong>
            </span>
          )}
        </div>
        <p className="fc-section-subtitle">
          Click a persona to switch instantly. Real session, real RLS, real data. Actions trigger real emails and notifications.
        </p>
        <div className="fc-persona-grid">
          {personas.map((persona) => {
            const isActive = currentPersonaId === persona.id;
            return (
              <button
                key={persona.id}
                type="button"
                onClick={() => handlePersonaSwitch(persona.id)}
                disabled={switching}
                className={`fc-persona-card ${isActive ? 'fc-persona-active' : ''}`}
                style={{
                  borderLeftColor: persona.color,
                  background: isActive ? `${persona.color}15` : 'transparent',
                }}
                data-testid={`fc-persona-${persona.id}`}
              >
                <div className="fc-persona-card-header">
                  <span className="fc-persona-dot" style={{ background: persona.color }} />
                  <span className="fc-persona-label">{persona.label}</span>
                  {isActive && <span className="fc-persona-active-badge">ACTIVE</span>}
                </div>
                <div className="fc-persona-card-desc">{persona.description}</div>
                <div className="fc-persona-card-meta">
                  <span>{persona.role}</span>
                  <span>·</span>
                  <span>{persona.approvalStatus}</span>
                  <span>·</span>
                  <span>{persona.tenantLabel}</span>
                </div>
              </button>
            );
          })}
        </div>
        {isRoleplaying && (
          <button
            type="button"
            onClick={() => { exitRoleplay(); navigate('/founder-cockpit', { replace: true }); }}
            disabled={switching}
            className="fc-exit-roleplay-btn"
          >
            {switching ? 'Exiting...' : '✕ Exit Roleplay & Return to Cockpit'}
          </button>
        )}
      </div>

      {/* ─── UI Recovery Quick Access (FC-UI-11 → FC-UI-16) ──────────── */}
      <div className="fc-section">
        <div className="fc-section-header">
          <h2>UI Recovery Screens</h2>
          {isRoleplaying && (
            <span className="fc-roleplay-active">
              Viewing as <strong style={{ color: activePersona.color }}>{activePersona.label}</strong>
            </span>
          )}
        </div>
        <p className="fc-section-subtitle">
          Switch to a persona above, then click any screen below to jump straight to it.
          Greyed-out screens are not accessible to the current persona.
        </p>
        <div className="fc-panels-grid">
          {UI_RECOVERY_SCREENS.map((screen) => {
            const effectiveRole = getEffectiveRole(activePersona?.role) || activePersona?.role;
            const accessible = !isRoleplaying || screen.roles.map((r) => getEffectiveRole(r) || r).includes(effectiveRole);
            return (
              <button
                key={screen.id}
                type="button"
                onClick={() => accessible && handlePanelNavigate(screen.route)}
                disabled={!accessible}
                className="fc-panel-card"
                data-testid={`fc-recovery-${screen.id}`}
                style={!accessible ? { opacity: 0.4, cursor: 'not-allowed' } : {}}
              >
                <div className="fc-panel-card-icon">
                  <Icon name={screen.icon} />
                </div>
                <div className="fc-panel-card-body">
                  <div className="fc-panel-card-label">
                    {screen.label}
                    <span className="fc-task-badge">{screen.task}</span>
                  </div>
                  <div className="fc-panel-card-desc">{screen.description}</div>
                  {!accessible && (
                    <div className="fc-panel-card-desc" style={{ color: 'var(--fc-error)', fontSize: '11px' }}>
                      Not available for {activePersona?.label}
                    </div>
                  )}
                </div>
                <div className="fc-panel-card-arrow">{accessible ? '→' : '🔒'}</div>
              </button>
            );
          })}
        </div>
      </div>

      {/* ─── System Dashboard ───────────────────────────────────────── */}
      <div className="fc-section">
        <div className="fc-section-header">
          <h2>System Dashboard</h2>
        </div>
        <p className="fc-section-subtitle">
          Quick access to all system consoles. Click any panel to manage that system.
        </p>
        <div className="fc-panels-grid">
          {SYSTEM_PANELS.map((panel) => (
            <SystemPanelCard key={panel.id} panel={panel} onNavigate={handlePanelNavigate} />
          ))}
        </div>
      </div>

      {/* ─── Tenant Management ────────────────────────────────────────── */}
      <div className="fc-section">
        <TenantManagementPanel />
      </div>

      {/* ─── View As Role ─────────────────────────────────────────────── */}
      <div className="fc-section">
        <ViewAsRoleSelector />
      </div>

      {/* ─── Two-column: Activity Feed + Email Outbox ───────────────── */}
      <div className="fc-two-col">
        {/* Activity Feed */}
        <div className="fc-section fc-activity-section">
          <div className="fc-section-header">
            <h2>Activity Feed</h2>
            {activityFeed.length > 0 && (
              <button type="button" onClick={clearActivityFeed} className="fc-clear-btn">
                Clear
              </button>
            )}
          </div>
          <div className="fc-activity-list">
            {activityFeed.length === 0 && (
              <div className="fc-empty">
                No activity yet. Switch to a persona and perform actions to see the timeline here.
              </div>
            )}
            {activityFeed.map((entry) => (
              <ActivityEntry key={entry.id} entry={entry} />
            ))}
          </div>
        </div>

        {/* Email Outbox */}
        <div className="fc-section">
          <EmailOutbox />
        </div>
      </div>

      {/* ─── Notification Channels ──────────────────────────────────── */}
      <div className="fc-section">
        <NotificationChannelStatus />
      </div>

      {/* ─── Footer ─────────────────────────────────────────────────── */}
      <div className="fc-cockpit-footer">
        <p>
          ForgeCircle Founder QA Cockpit · Internal tool · super_admin only ·
          Real sessions, real RLS, real data · Do not expose to end users
        </p>
      </div>
    </div>
  );
};

export default FounderCockpit;
