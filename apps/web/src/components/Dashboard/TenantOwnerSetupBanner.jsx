/**
 * TenantOwnerSetupBanner — Shows a setup checklist for new tenant owners.
 *
 * Appears at the top of the admin dashboard for institute_owner role users
 * who haven't completed their initial setup. Dismissal is session-only
 * ("Hide until later") — the banner reappears on next login until setup
 * is actually complete. This prevents permanent abandonment.
 *
 * Checklist items:
 *   1. Brand your portal (set custom color/name)
 *   2. Invite your team (add at least one member)
 *   3. Explore key features (visit directory, events, jobs)
 */
import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import { getEffectiveRole } from '../../utils/roleRouting';
import logger from '../../utils/logger';
import {
  CheckCircleIcon,
  ExclamationTriangleIcon,
  XMarkIcon,
  PaintBrushIcon,
  UserPlusIcon,
  SparklesIcon,
} from '@heroicons/react/24/outline';

// Session-only dismissal key — cleared on page reload / new session.
// This is NOT a permanent dismissal. The banner reappears until setup is complete.
const HIDE_KEY = 'fc_tenant_owner_setup_hidden_session';

export default function TenantOwnerSetupBanner() {
  const { user, appContext } = useAuth();
  const [dismissed, setDismissed] = useState(false);
  const [setupState, setSetupState] = useState({
    hasBranding: false,
    hasTeamMembers: false,
    hasExplored: false,
  });
  const [loading, setLoading] = useState(true);

  // Only show for institute_owner role (use getEffectiveRole for canonical role resolution)
  const effectiveRole = getEffectiveRole(appContext);
  const isInstituteOwner = effectiveRole === 'institute_owner';

  useEffect(() => {
    if (!isInstituteOwner) return;
    // Session-only hide — banner reappears on next login/session
    setDismissed(sessionStorage.getItem(HIDE_KEY) === 'true');
  }, [isInstituteOwner]);

  useEffect(() => {
    if (!isInstituteOwner || dismissed || !user?.id) return;
    let cancelled = false;

    async function checkSetupState() {
      try {
        // Get tenant info to check branding
        const { data: tenantData } = await supabase
          .from('tenants')
          .select('primary_color, settings')
          .eq('id', appContext?.tenant_id)
          .single();

        // Check member count
        const { count: memberCount } = await supabase
          .from('tenant_memberships')
          .select('*', { count: 'exact', head: true })
          .eq('tenant_id', appContext?.tenant_id)
          .eq('is_active', true);

        if (cancelled) return;

        const hasCustomBranding =
          tenantData?.primary_color && tenantData.primary_color !== '#2563EB';
        const hasTeamMembers = (memberCount || 0) > 1;
        // "Explore" is marked complete only when the user has actually visited
        // a feature page — tracked via sessionStorage so it persists within the
        // session but resets on new login (re-encouraging exploration).
        const hasExplored = sessionStorage.getItem('fc_tenant_owner_explored') === 'true';

        setSetupState({
          hasBranding: !!hasCustomBranding,
          hasTeamMembers,
          hasExplored,
        });
      } catch (err) {
        logger.error('TenantOwnerSetupBanner check failed', err);
      } finally {
        if (!cancelled) setLoading(false);
      }
    }

    checkSetupState();
    return () => { cancelled = true; };
  }, [isInstituteOwner, dismissed, user?.id, appContext?.tenant_id]);

  if (!isInstituteOwner || dismissed || loading) return null;

  const allComplete = setupState.hasBranding && setupState.hasTeamMembers && setupState.hasExplored;
  if (allComplete) return null;

  const handleDismiss = () => {
    // Session-only hide — banner reappears on next session/login
    sessionStorage.setItem(HIDE_KEY, 'true');
    setDismissed(true);
  };

  const checklist = [
    {
      label: 'Brand your portal',
      description: 'Set your institution name, colors, and logo',
      done: setupState.hasBranding,
      icon: PaintBrushIcon,
      link: '/institution/setup',
      linkText: 'Set up branding →',
    },
    {
      label: 'Invite your team',
      description: 'Add admins, placement officers, and coordinators',
      done: setupState.hasTeamMembers,
      icon: UserPlusIcon,
      link: '/admin/invites',
      linkText: 'Invite members →',
    },
    {
      label: 'Explore key features',
      description: 'Visit the alumni directory, events, and job board',
      done: setupState.hasExplored,
      icon: SparklesIcon,
      link: '/directory',
      linkText: 'Explore →',
    },
  ];

  const completedCount = checklist.filter((c) => c.done).length;

  return (
    <div
      className="rounded-xl border border-blue-200 bg-blue-50 p-5 mb-6"
      data-testid="tenant-owner-setup-banner"
      role="region"
      aria-label="Setup checklist"
    >
      <div className="flex items-start justify-between mb-3">
        <div className="flex items-center gap-2">
          <ExclamationTriangleIcon className="w-5 h-5 text-blue-600" />
          <h2 className="text-sm font-semibold text-blue-900">
            Welcome to ForgeCircle! Complete your setup ({completedCount}/{checklist.length})
          </h2>
        </div>
        <button
          onClick={handleDismiss}
          className="text-blue-400 hover:text-blue-600"
          aria-label="Hide setup banner until later"
          title="Hide until later — will reappear on your next login"
        >
          <XMarkIcon className="w-5 h-5" />
        </button>
      </div>

      <div className="space-y-2">
        {checklist.map((item) => {
          const Icon = item.icon;
          return (
            <div
              key={item.label}
              className={`flex items-center gap-3 rounded-lg p-3 ${
                item.done ? 'bg-green-50 border border-green-200' : 'bg-white border border-slate-200'
              }`}
            >
              {item.done ? (
                <CheckCircleIcon className="w-5 h-5 text-green-600 flex-shrink-0" />
              ) : (
                <Icon className="w-5 h-5 text-blue-600 flex-shrink-0" />
              )}
              <div className="flex-1">
                <div className={`text-sm font-medium ${item.done ? 'text-green-900' : 'text-slate-900'}`}>
                  {item.label}
                </div>
                <div className="text-xs text-slate-500">{item.description}</div>
              </div>
              {!item.done && (
                <Link
                  to={item.link}
                  onClick={() => {
                    if (item.label === 'Explore key features') {
                      sessionStorage.setItem('fc_tenant_owner_explored', 'true');
                    }
                  }}
                  className="text-sm font-medium text-blue-600 hover:text-blue-700 flex-shrink-0"
                >
                  {item.linkText}
                </Link>
              )}
            </div>
          );
        })}
      </div>
    </div>
  );
}
