import React, { useState, useEffect } from 'react';
import { useNavigate, Navigate } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import { useTenant } from '../contexts/TenantContext';
import { rpcWithRetry } from '../utils/rpcWithRetry';
import logger from '../utils/logger';
import { getDisciplines, getDisciplineTheme } from '../services/templateService';

export default function InstitutionSignupPage() {
  const { user, loading: authLoading } = useAuth();
  const { tenant } = useTenant();
  const navigate = useNavigate();
  const [form, setForm] = useState({
    name: '',
    slug: '',
    domain: '',
    discipline: 'generic',
    primaryColor: '#475569',
  });
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState(null);
  const [disciplines, setDisciplines] = useState([]);

  useEffect(() => {
    getDisciplines().then(setDisciplines);
  }, []);

  useEffect(() => {
    getDisciplineTheme(form.discipline).then((theme) => {
      setForm((prev) => ({ ...prev, primaryColor: theme.primaryColor }));
    });
  }, [form.discipline]);

  // If the user already created a self-serve institution (non-default tenant), send them to admin
  useEffect(() => {
    if (tenant?.id && tenant.id !== '00000000-0000-0000-0000-000000000001' && tenant.slug !== 'default') {
      navigate('/admin/institution', { replace: true });
    }
  }, [tenant, navigate]);

  const handleChange = (e) => {
    const { name, value } = e.target;
    setForm((prev) => ({ ...prev, [name]: value }));
  };

  const handleSlugChange = (e) => {
    const raw = e.target.value;
    const slug = raw.toLowerCase().replace(/[^a-z0-9-]+/g, '-').replace(/^-+|-+$/g, '');
    setForm((prev) => ({ ...prev, slug }));
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setSubmitting(true);
    setError(null);

    try {
      if (!form.name || form.name.length < 2) throw new Error('Institution name is required');
      if (!form.slug || form.slug.length < 2) throw new Error('Institution slug is required');

      const { data: tenantId, error: rpcError } = await rpcWithRetry('create_institution', {
        p_name: form.name.trim(),
        p_slug: form.slug,
        p_domain: form.domain?.trim() || null,
        p_primary_color: form.primaryColor,
        p_discipline: form.discipline,
      });

      if (rpcError) throw rpcError;
      if (!tenantId) throw new Error('Institution creation did not return a tenant ID');

      logger.info('Institution created', { tenantId, slug: form.slug });
      navigate('/institution/setup', { replace: true });
    } catch (err) {
      logger.error('Institution signup failed', err);
      // CIRCLE-728: Show user-friendly message for authorization errors (42501)
      const pgCode = err?.code || '';
      const errMsg = err?.message || '';
      if (pgCode === '42501' || /Only platform administrators/i.test(errMsg)) {
        setError('Only platform administrators can create institutions. Please contact support if you believe this is an error.');
      } else if (/slug.*already taken/i.test(errMsg)) {
        setError('This institution slug is already taken. Please choose a different one.');
      } else {
        setError(errMsg || 'Could not create institution. Please try again.');
      }
    } finally {
      setSubmitting(false);
    }
  };

  if (authLoading) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-[var(--fc-bg)] text-[var(--fc-text-body)]">
        Loading…
      </div>
    );
  }

  if (!user) {
    return <Navigate to="/login" state={{ from: '/institution/signup' }} replace />;
  }

  return (
    <div className="min-h-screen flex items-center justify-center bg-[var(--fc-bg)] p-4">
      <div className="fc-card w-full max-w-lg p-8">
        <h1 className="text-2xl font-bold text-[var(--fc-text-heading)] mb-2">
          Create your institution
        </h1>
        <p className="text-[var(--fc-text-body)] mb-6">
          Set up a dedicated portal for your college, school, or alumni network.
        </p>

        <form onSubmit={handleSubmit} className="space-y-5">
          <div>
            <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">
              Institution name
            </label>
            <input
              name="name"
              type="text"
              value={form.name}
              onChange={handleChange}
              placeholder="e.g. SRM Institute of Technology"
              className="w-full rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-4 py-2.5 text-sm text-[var(--fc-text-heading)] focus:outline-none focus:ring-2 focus:ring-[var(--fc-primary)]"
              required
            />
          </div>

          <div>
            <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">
              Short slug
            </label>
            <div className="flex items-center rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-4 focus-within:ring-2 focus-within:ring-[var(--fc-primary)]">
              <span className="text-sm text-[var(--fc-text-muted)] select-none">/portal/</span>
              <input
                name="slug"
                type="text"
                value={form.slug}
                onChange={handleSlugChange}
                placeholder="srmtech"
                className="flex-1 bg-transparent px-0 py-2.5 text-sm text-[var(--fc-text-heading)] focus:outline-none"
                required
              />
            </div>
          </div>

          <div>
            <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">
              Discipline template
            </label>
            <select
              name="discipline"
              value={form.discipline}
              onChange={handleChange}
              className="w-full rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-4 py-2.5 text-sm text-[var(--fc-text-heading)] focus:outline-none focus:ring-2 focus:ring-[var(--fc-primary)]"
            >
              {disciplines.map((d) => (
                <option key={d.discipline_key} value={d.discipline_key}>
                  {d.display_name}
                </option>
              ))}
            </select>
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">
                Primary color
              </label>
              <div className="flex items-center gap-3 rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-3 py-2">
                <input
                  type="color"
                  name="primaryColor"
                  value={form.primaryColor}
                  onChange={handleChange}
                  className="h-8 w-8 cursor-pointer border-0 bg-transparent p-0"
                />
                <span className="text-xs text-[var(--fc-text-muted)] font-mono">{form.primaryColor}</span>
              </div>
            </div>

            <div>
              <label className="block text-sm font-semibold text-[var(--fc-text-heading)] mb-1">
                Custom domain (optional)
              </label>
              <input
                name="domain"
                type="text"
                value={form.domain}
                onChange={handleChange}
                placeholder="alumni.srmtech.edu"
                className="w-full rounded-xl border border-[var(--fc-border)] bg-[var(--fc-surface-soft)] px-4 py-2.5 text-sm text-[var(--fc-text-heading)] focus:outline-none focus:ring-2 focus:ring-[var(--fc-primary)]"
              />
            </div>
          </div>

          {error && (
            <div className="rounded-xl bg-[var(--fc-error-soft)] px-4 py-3 text-sm text-[var(--fc-error-text)]">
              {error}
            </div>
          )}

          <button
            type="submit"
            disabled={submitting}
            className="fc-btn-primary w-full"
          >
            {submitting ? 'Creating institution…' : 'Create institution'}
          </button>
        </form>
      </div>
    </div>
  );
}
