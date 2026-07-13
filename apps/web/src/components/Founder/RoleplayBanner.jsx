/**
 * RoleplayBanner.jsx — Persistent banner shown when founder is roleplaying.
 *
 * Shows:
 * - Current persona name + role + email
 * - Color-coded badge
 * - Exit Roleplay button
 * - Warning that actions are real
 *
 * Renders as a fixed bar at the top of the screen, above all content.
 * Only visible when isRoleplaying === true.
 */

import React from 'react';
import { useNavigate } from 'react-router-dom';
import { useRoleplay } from '../../contexts/RoleplayContext';

const RoleplayBanner = () => {
  const { isRoleplaying, activePersona, exitRoleplay, switching } = useRoleplay();
  const navigate = useNavigate();

  if (!isRoleplaying || !activePersona) return null;

  const handleExit = async () => {
    await exitRoleplay();
    // Navigate to cockpit after exit
    navigate('/founder-cockpit', { replace: true });
  };

  return (
    <div
      className="roleplay-banner"
      style={{ borderLeftColor: activePersona.color }}
      role="alert"
      aria-live="polite"
    >
      <div className="roleplay-banner-content">
        {/* Persona badge */}
        <div
          className="roleplay-banner-badge"
          style={{ background: activePersona.color }}
          aria-hidden="true"
        >
          {activePersona.label.charAt(0)}
        </div>

        {/* Persona info */}
        <div className="roleplay-banner-info">
          <div className="roleplay-banner-title">
            <strong>ROLEPLAY MODE</strong>
            <span
              className="roleplay-banner-persona"
              style={{ color: activePersona.color }}
            >
              {activePersona.label}
            </span>
            <span className="roleplay-banner-role">({activePersona.role})</span>
          </div>
          <div className="roleplay-banner-email">
            {activePersona.email} · {activePersona.tenantLabel}
          </div>
        </div>

        {/* Warning */}
        <div className="roleplay-banner-warning">
          Actions are real — data, emails, and notifications will fire.
        </div>

        {/* Exit button */}
        <button
          type="button"
          onClick={handleExit}
          disabled={switching}
          className="roleplay-banner-exit"
          data-testid="roleplay-exit-btn"
        >
          {switching ? 'Exiting...' : '✕ Exit Roleplay'}
        </button>
      </div>
    </div>
  );
};

export default RoleplayBanner;
