import React, { useState, useEffect } from 'react';
import { useNavigate, Navigate } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { useTenant } from '../contexts/TenantContext';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';
import {
  getPublishedTemplatePacks,
  getProfileFieldTemplates,
  getModuleTemplates,
  getDisciplines,
  DISCIPLINE_THEME,
} from '../services/templateService';

export default function InstitutionSetupPage() {
  const { user, loading: authLoading } = useAuth();
  const { tenant, isLoading: tenantLoading } = useTenant();
  const navigate = useNavigate();

  const [step, setStep] = useState(1);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState(null);
  const [success, setSuccess] = useState(false);

  const [packs, setPacks] = useState([]);
  const [selectedDiscipline, setSelectedDiscipline] = useState('generic');
  const [previewFields, setPreviewFields] = useState([]);
  const [previewModules, setPreviewModules] = useState([]);
  const [disciplineThemes, setDisciplineThemes] = useState(DISCIPLINE_THEME);

  const [branding, setBranding] = useState({
    name: '',
    domain: '',
    primaryColor: DISCIPLINE_THEME.generic.primaryColor,
    sidebarBackground: DISCIPLINE_THEME.generic.sidebarBackground,
    logoUrl: '',
  });

  const [inviteInput, setInviteInput] = useState('');
  const [invites, setInvites] = useState([]);

  // Load published template packs and discipline themes on mount
  useEffect(() => {
    getPublishedTemplatePacks().then((data) => {
      setPacks(data);
    });
    getDisciplines().then((disciplines) => {
      const themeMap = { ...DISCIPLINE_THEME };
      disciplines.forEach((d) => {
        if (d.discipline_themes) {
          themeMap[d.code] = {
            primaryColor: d.discipline_themes.primary_color,
            sidebarBackground: d.discipline_themes.sidebar_background,
            accent: d.discipline_themes.accent,
            icon: d.discipline_themes.icon,
            label: d.discipline_themes.label,
          };
        }
      });
      setDisciplineThemes(themeMap);
    });
  }, []);

  // Update branding defaults when discipline changes
  useEffect(() => {
    const theme = disciplineThemes[selectedDiscipline] || disciplineThemes.generic;
    setBranding((prev) => ({
      ...prev,
      primaryColor: theme.primaryColor,
      sidebarBackground: theme.sidebarBackground,
    }));

    getProfileFieldTemplates(selectedDiscipline).then((fields) => {
      setPreviewFields(fields);
    });
    getModuleTemplates(selectedDiscipline).then((modules) => {
      setPreviewModules(modules);
    });
  }, [selectedDiscipline, disciplineThemes]);

  // Hydrate from existing tenant
  useEffect(() => {
    if (tenant) {
      const discipline = tenant.settings?.discipline || 'generic';
      setSelectedDiscipline(discipline);
      setBranding((prev) => ({
        ...prev,
        name: tenant.name || prev.name,
        domain: tenant.domain || prev.domain,
        primaryColor: tenant.primary_color || disciplineThemes[discipline]?.primaryColor || prev.primaryColor,
        sidebarBackground: tenant.sidebar_background || disciplineThemes[discipline]?.sidebarBackground || prev.sidebarBackground,
        logoUrl: tenant.logo_url || prev.logoUrl,
      }));
    }
  }, [tenant, disciplineThemes]);

  const handleBrandingChange = (e) => {
    const { name, value } = e.target;
    setBranding((prev) => ({ ...prev, [name]: value }));
  };

  const addInvite = () => {
    const email = inviteInput.trim().toLowerCase();
    if (!email || !email.includes('@')) return;
    if (invites.find((i) => i.email === email)) return;
    setInvites((prev) => [...prev, { email, role: 'admin' }]);
    setInviteInput('');
  };

  const updateInviteRole = (email, role) => {
    setInvites((prev) => prev.map((i) => (i.email === email ? { ...i, role } : i)));
  };

  const removeInvite = (email) => {
    setInvites((prev) => prev.filter((i) => i.email !== email));
  };

  const saveBranding = async () => {
    setSubmitting(true);
    setError(null);
    try {
      const { data, error: rpcError } = await supabase.rpc('update_institution_branding', {
        p_tenant_id: tenant.id,
        p_name: branding.name.trim() || null,
        p_domain: branding.domain?.trim() || null,
        p_primary_color: branding.primaryColor,
        p_logo_url: branding.logoUrl?.trim() || null,
        p_sidebar_background: branding.sidebarBackground,
        p_discipline: selectedDiscipline,
      });
      if (rpcError) throw rpcError;
      logger.info('Institution branding updated', { tenantId: tenant.id, discipline: selectedDiscipline });
      return data;
    } catch (err) {
      logger.error('Branding update failed', err);
      throw err;
    } finally {
      setSubmitting(false);
    }
  };

  const sendInvites = async () => {
    setSubmitting(true);
    setError(null);
    try {
      const results = await Promise.all(
        invites.map(({ email, role }) =>
          supabase.rpc('create_tenant_invitation', {
            p_tenant_id: tenant.id,
            p_email: email,
            p_role: role,
          })
        )
      );
      const firstError = results.find((r) => r.error)?.error;
      if (firstError) throw firstError;
      logger.info('Invitations created', { count: invites.length });
    } catch (err) {
      logger.error('Invite creation failed', err);
      throw err;
    } finally {
      setSubmitting(false);
    }
  };

  const handleNext = async () => {
    if (step === 1) {
      setStep(2);
    } else if (step === 2) {
      try {
        await saveBranding();
        const { error: applyError } = await supabase.rpc('apply_template_pack', {
          p_tenant_id: tenant.id,
          p_discipline: selectedDiscipline,
        });
        if (applyError) throw applyError;
        setStep(3);
      } catch (err) {
        setError(err?.message || 'Could not save branding');
      }
    } else if (step === 3) {
      try {
        if (invites.length > 0) await sendInvites();
        setSuccess(true);
        setTimeout(() => navigate('/admin/institution', { replace: true }), 1500);
      } catch (err) {
        setError(err?.message || 'Could not send invites');
      }
    }
  };

  const handleBack = () => {
    if (step > 1) setStep((s) => s - 1);
  };

  if (authLoading || tenantLoading) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-[var(--fc-bg)] text-[var(--fc-text-body)]">
        Loading…
      </div>
    );
  }

  if (!user) return <Navigate to="/login" state={{ from: '/institution/setup' }} replace />;
  if (tenant?.id === '00000000-0000-0000-0000-000000000001' || tenant?.slug === 'default') {
    return <Navigate to="/institution/signup" replace />;
  }

  const progress = step === 1 ? 33 : step === 2 ? 66 : 100;

  return (
    <div className="min-h-screen bg-[var(--fc-bg)] p-4 md:p-8">
      <div className="mx-auto max-w-3xl">
        <div className="mb-8">
          <h1 className="text-2xl font-bold text-[var(--fc-text-heading)]">
            {step === 1 && 'Choose your discipline template'}
            {step === 2 && 'Brand your portal'}
            {step === 3 && 'Invite your team'}
          </h1>
          <div className="mt-2 h-1.5 w-full rounded-full bg-[var(--fc-border)] overflow-hidden">
            <div
              className="h-full rounded-full bg-[var(--fc-primary)] transition-all"
              style={{ width: `${progress}%` }}
            />
          </div>
        </div>

        <div className="fc-card p-6 md:p-8">
          {step === 1 ? (
            <div className="space-y-6">
              <p className="text-[var(--fc-text-body)]">
                Pick a starting template for your alumni network. Each template includes discipline-specific profile fields and modules.
              </p>

              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                {(packs.length > 0 ? packs : [{
                  discipline: 'generic',
                  display_name: 'Generic Alumni Network',
                  description: 'Default pack for a general alumni community.',
                }]).map((pack) => {
                  const theme = disciplineThemes[pack.discipline] || disciplineThemes.generic;
                  const isSelected = selectedDiscipline === pack.discipline;
                  return (
                    <button
                      key={pack.discipline}
                      type="button"
                      onClick={() => setSelectedDiscipline(pack.discipline)}
                      className={`text-left rounded-2xl border-2 p-5 transition-all ${
                        isSelected
                          ? 'border-[var(--fc-primary)] bg-[var(--fc-surface-soft)]'
                          : 'border-[var(--fc-border)] bg-[var(--fc-surface)] hover:border-[var(--fc-primary)]'
                      }`}
                    >
                      <div className="flex items-start justify-between">
                        <span className="text-2xl">{theme.icon}</span>
                        {isSelected && (
                          <span className="rounded-full bg-[var(--fc-primary)] text-white text-xs px-2 py-0.5">
                            Selected
                          </span>
                        )}
                      </div>
                      <h3 className="mt-3 font-semibold text-[var(--fc-text-heading)]">
                        {pack.display_name || theme.label}
                      </h3>
                      <p className="mt-1 text-sm text-[var(--fc-text-muted)]">
                        {pack.description || 'Discipline-specific fields and modules.'}
                      </p>
                    </button>
                  );
                })}
              </div>

              {previewFields.length > 0 && (
                <div className="rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] p-4">
                  <h4 className="text-sm font-semibold text-[var(--fc-text-heading)] mb-2">
                    Preview of {selectedDiscipline} profile fields
                  </h4>
                  <div className="flex flex-wrap gap-2">
                    {previewFields.map((field) => (
                      <span
                        key={field.field_key}
                        className="inline-flex items-center rounded-full bg-[var(--fc-surface)] px-3 py-1 text-xs font-medium text-[var(--fc-text-body)] border border-[var(--fc-border)]"
                      >
                        {field.label}
                        {field.is_required && <span className="ml-1 text-[var(--fc-error)]">*</span>}
                      </span>
                    ))}
                  </div>
                </div>
              )}

              {previewModules.length > 0 && (
                <div className="rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] p-4">
                  <h4 className="text-sm font-semibold text-[var(--fc-text-heading)] mb-2">
                    Included {selectedDiscipline} modules
                  </h4>
                  <ul className="list-disc list-inside text-xs text-[var(--fc-text-body)] space-y-1">
                    {previewModules.map((mod) => (
                      <li key={mod.module}>{mod.module}</li>
                    ))}
                  </ul>
                </div>
              )}
            </div>
          ) : step === 2 ? (
            <div className="space-y-5">
              <div>
                <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">
                  Institution name
                </label>
                <input
                  name="name"
                  type="text"
                  value={branding.name}
                  onChange={handleBrandingChange}
                  className="w-full rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-4 py-2.5 text-sm text-[var(--fc-text-heading)] focus:outline-none focus:ring-2 focus:ring-[var(--fc-primary)]"
                />
              </div>

              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div>
                  <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">
                    Primary color
                  </label>
                  <div className="flex items-center gap-3 rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-3 py-2">
                    <input
                      type="color"
                      name="primaryColor"
                      value={branding.primaryColor}
                      onChange={handleBrandingChange}
                      className="h-8 w-8 cursor-pointer border-0 bg-transparent p-0"
                    />
                    <span className="text-xs text-[var(--fc-text-muted)] font-mono">{branding.primaryColor}</span>
                  </div>
                </div>
                <div>
                  <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">
                    Sidebar background
                  </label>
                  <div className="flex items-center gap-3 rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-3 py-2">
                    <input
                      type="color"
                      name="sidebarBackground"
                      value={branding.sidebarBackground}
                      onChange={handleBrandingChange}
                      className="h-8 w-8 cursor-pointer border-0 bg-transparent p-0"
                    />
                    <span className="text-xs text-[var(--fc-text-muted)] font-mono">{branding.sidebarBackground}</span>
                  </div>
                </div>
              </div>

              <div>
                <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">
                  Logo URL
                </label>
                <input
                  name="logoUrl"
                  type="url"
                  value={branding.logoUrl}
                  onChange={handleBrandingChange}
                  placeholder="https://yourcdn.com/logo.png"
                  className="w-full rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-4 py-2.5 text-sm text-[var(--fc-text-heading)] focus:outline-none focus:ring-2 focus:ring-[var(--fc-primary)]"
                />
              </div>

              <div>
                <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">
                  Custom domain (optional)
                </label>
                <input
                  name="domain"
                  type="text"
                  value={branding.domain}
                  onChange={handleBrandingChange}
                  placeholder="alumni.srmtech.edu"
                  className="w-full rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-4 py-2.5 text-sm text-[var(--fc-text-heading)] focus:outline-none focus:ring-2 focus:ring-[var(--fc-primary)]"
                />
              </div>

              <div className="rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] p-4">
                <p className="text-sm text-[var(--fc-text-body)]">
                  <strong>Selected template:</strong> {disciplineThemes[selectedDiscipline]?.label || selectedDiscipline}
                </p>
                <p className="text-xs text-[var(--fc-text-muted)] mt-1">
                  Colors are pre-filled from the template, but you can override them.
                </p>
              </div>
            </div>
          ) : (
            <div className="space-y-5">
              <p className="text-[var(--fc-text-body)]">
                Invite colleagues, faculty, or alumni coordinators to help manage the institution.
              </p>

              <div className="flex gap-2">
                <input
                  type="email"
                  value={inviteInput}
                  onChange={(e) => setInviteInput(e.target.value)}
                  onKeyDown={(e) => e.key === 'Enter' && addInvite()}
                  placeholder="colleague@institution.edu"
                  className="flex-1 rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-4 py-2.5 text-sm text-[var(--fc-text-heading)] focus:outline-none focus:ring-2 focus:ring-[var(--fc-primary)]"
                />
                <button type="button" onClick={addInvite} className="fc-btn-secondary">
                  Add
                </button>
              </div>

              {invites.length > 0 && (
                <div className="space-y-2">
                  {invites.map((invite) => (
                    <div
                      key={invite.email}
                      className="flex items-center justify-between rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-4 py-2"
                    >
                      <span className="text-sm text-[var(--fc-text-heading)]">{invite.email}</span>
                      <div className="flex items-center gap-2">
                        <select
                          value={invite.role}
                          onChange={(e) => updateInviteRole(invite.email, e.target.value)}
                          className="rounded-lg border border-[var(--fc-border)] bg-[var(--fc-surface)] px-2 py-1 text-xs"
                        >
                          <option value="admin">Admin</option>
                          <option value="placement_officer">Placement Officer</option>
                          <option value="alumni">Alumni</option>
                        </select>
                        <button
                          type="button"
                          onClick={() => removeInvite(invite.email)}
                          className="text-xs text-[var(--fc-error)]"
                        >
                          Remove
                        </button>
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </div>
          )}

          {error && (
            <div className="mt-5 rounded-xl bg-[var(--fc-error-soft)] px-4 py-3 text-sm text-[var(--fc-error-text)]">
              {error}
            </div>
          )}

          {success && (
            <div className="mt-5 rounded-xl bg-[var(--fc-success-soft)] px-4 py-3 text-sm text-[var(--fc-success-text)]">
              Setup complete. Redirecting to your institution admin…
            </div>
          )}

          <div className="mt-6 flex justify-between">
            {step > 1 ? (
              <button
                type="button"
                onClick={handleBack}
                disabled={submitting || success}
                className="fc-btn-secondary"
              >
                Back
              </button>
            ) : (
              <span />
            )}
            <button
              type="button"
              onClick={handleNext}
              disabled={submitting || success}
              className="fc-btn-primary"
            >
              {submitting
                ? 'Saving…'
                : step === 1
                ? 'Next: Brand your portal'
                : step === 2
                ? 'Next: Invite team'
                : 'Finish setup'}
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
