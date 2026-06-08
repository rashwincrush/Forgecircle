import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import { useDegreePrograms } from '../../hooks/useDegreePrograms';
import { useDepartments } from '../../hooks/useDepartments';
import AvatarService from '../../services/avatar';

// ─── tiny inline icons (no new dep) ──────────────────────────────────────────
function IconCheck() {
  return (
    <svg className="w-5 h-5" fill="none" stroke="currentColor" strokeWidth="2.5" viewBox="0 0 24 24" aria-hidden="true">
      <path strokeLinecap="round" strokeLinejoin="round" d="M4.5 12.75l6 6 9-13.5" />
    </svg>
  );
}
function IconAlert() {
  return (
    <svg className="w-4 h-4 shrink-0 mt-0.5" fill="currentColor" viewBox="0 0 20 20" aria-hidden="true">
      <path fillRule="evenodd" d="M8.485 2.495c.673-1.167 2.357-1.167 3.03 0l6.28 10.875c.673 1.167-.17 2.625-1.516 2.625H3.72c-1.347 0-2.189-1.458-1.515-2.625L8.485 2.495zM10 5a.75.75 0 01.75.75v3.5a.75.75 0 01-1.5 0v-3.5A.75.75 0 0110 5zm0 9a1 1 0 100-2 1 1 0 000 2z" clipRule="evenodd" />
    </svg>
  );
}
function IconCamera() {
  return (
    <svg className="w-6 h-6 text-slate-400" fill="none" stroke="currentColor" strokeWidth="1.5" viewBox="0 0 24 24" aria-hidden="true">
      <path strokeLinecap="round" strokeLinejoin="round" d="M6.827 6.175A2.31 2.31 0 015.186 7.23c-.38.054-.757.112-1.134.175C2.999 7.58 2.25 8.507 2.25 9.574V18a2.25 2.25 0 002.25 2.25h15A2.25 2.25 0 0021.75 18V9.574c0-1.067-.75-1.994-1.802-2.169a47.865 47.865 0 00-1.134-.175 2.31 2.31 0 01-1.64-1.055l-.822-1.316a2.192 2.192 0 00-1.736-1.039 48.774 48.774 0 00-5.232 0 2.192 2.192 0 00-1.736 1.039l-.821 1.316z" />
      <path strokeLinecap="round" strokeLinejoin="round" d="M16.5 12.75a4.5 4.5 0 11-9 0 4.5 4.5 0 019 0zM18.75 10.5h.008v.008h-.008V10.5z" />
    </svg>
  );
}
function IconSpinner({ className = 'w-4 h-4' }) {
  return (
    <svg className={`${className} animate-spin`} fill="none" viewBox="0 0 24 24" aria-hidden="true">
      <circle className="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4" />
      <path className="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z" />
    </svg>
  );
}

const CURRENT_YEAR = new Date().getFullYear();

// ─── Field component ──────────────────────────────────────────────────────────
function Field({ label, name, type = 'text', placeholder, required, readOnly, value, onChange, error, helpText, min, max, autoComplete }) {
  const errorId = error ? `${name}-error` : undefined;
  const helpId  = helpText ? `${name}-help` : undefined;
  const describedBy = [errorId, helpId].filter(Boolean).join(' ') || undefined;
  return (
    <div className="space-y-1">
      <label htmlFor={name} className="block text-sm font-medium text-slate-700">
        {label}
        {required  && <span className="text-red-500 ml-0.5" aria-hidden="true">*</span>}
        {!required && <span className="ml-1 text-xs font-normal text-slate-400">(optional)</span>}
      </label>
      <input
        id={name}
        name={name}
        type={type}
        value={value ?? ''}
        onChange={onChange}
        placeholder={placeholder}
        readOnly={readOnly}
        required={required}
        aria-required={required ? 'true' : undefined}
        aria-invalid={error ? 'true' : undefined}
        aria-describedby={describedBy}
        min={min}
        max={max}
        autoComplete={autoComplete}
        className={[
          'form-input',
          error ? 'form-input-error' : '',
          readOnly ? 'bg-slate-50 cursor-default select-all' : '',
        ].join(' ')}
      />
      {helpText && !error && <p id={helpId} className="form-help">{helpText}</p>}
      {error            && (
        <p id={errorId} className="form-error" role="alert">
          <IconAlert />
          {error}
        </p>
      )}
    </div>
  );
}

// ─── Select component ─────────────────────────────────────────────────────────
function SelectField({ label, name, value, onChange, options, required, error, placeholder }) {
  const errorId = error ? `${name}-error` : undefined;
  return (
    <div className="space-y-1">
      <label htmlFor={name} className="block text-sm font-medium text-slate-700">
        {label}
        {required  && <span className="text-red-500 ml-0.5" aria-hidden="true">*</span>}
        {!required && <span className="ml-1 text-xs font-normal text-slate-400">(optional)</span>}
      </label>
      <select
        id={name}
        name={name}
        value={value}
        onChange={onChange}
        required={required}
        aria-required={required ? 'true' : undefined}
        aria-invalid={error ? 'true' : undefined}
        aria-describedby={errorId}
        className={['form-input', error ? 'form-input-error' : ''].join(' ')}
      >
        <option value="" disabled>{placeholder || `Select ${label.toLowerCase()}`}</option>
        {options.map((o) => (
          <option key={o.code} value={o.code}>{o.label}</option>
        ))}
      </select>
      {error && (
        <p id={errorId} className="form-error" role="alert">
          <IconAlert />
          {error}
        </p>
      )}
    </div>
  );
}

// ─── Avatar picker ────────────────────────────────────────────────────────────
function AvatarPicker({ prefillUrl, onFileChange, previewUrl, onPreviewClear }) {
  const inputRef = useRef(null);

  const handleFile = (e) => {
    const file = e.target.files?.[0];
    if (!file) return;
    if (file.size > 3 * 1024 * 1024) {
      // surfaced via form-level error in parent; just ignore oversized here
      e.target.value = '';
      return;
    }
    onFileChange(file);
  };

  const displayUrl = previewUrl || prefillUrl;

  return (
    <div className="space-y-1">
      <span className="block text-sm font-medium text-slate-700">
        Profile photo
        <span className="ml-1 text-xs font-normal text-slate-400">(optional)</span>
      </span>
      <div className="flex items-center gap-4">
        {/* Avatar preview */}
        <button
          type="button"
          onClick={() => inputRef.current?.click()}
          className="relative w-16 h-16 rounded-full bg-slate-100 border-2 border-dashed border-slate-300 flex items-center justify-center shrink-0 overflow-hidden hover:border-ocean-400 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
          aria-label="Upload profile photo"
        >
          {displayUrl
            ? <img src={displayUrl} alt="Profile preview" className="w-full h-full object-cover" />
            : <IconCamera />
          }
          {/* Overlay on hover */}
          {displayUrl && (
            <span className="absolute inset-0 bg-black/30 flex items-center justify-center opacity-0 hover:opacity-100 transition-opacity rounded-full">
              <IconCamera />
            </span>
          )}
        </button>
        <div className="space-y-1.5">
          <button
            type="button"
            onClick={() => inputRef.current?.click()}
            className="btn-secondary text-xs px-3 py-1.5"
          >
            {displayUrl ? 'Change photo' : 'Upload photo'}
          </button>
          {previewUrl && (
            <button
              type="button"
              onClick={onPreviewClear}
              className="block text-xs text-slate-500 hover:text-red-600 transition-colors"
            >
              Remove
            </button>
          )}
          <p className="text-xs text-slate-400">JPG, PNG, GIF · max 5 MB</p>
        </div>
      </div>
      <input
        ref={inputRef}
        type="file"
        accept="image/*"
        onChange={handleFile}
        className="sr-only"
        tabIndex={-1}
        aria-hidden="true"
      />
    </div>
  );
}

// ─── Success screen ───────────────────────────────────────────────────────────
function SuccessScreen({ onContinue }) {
  return (
    <div className="min-h-screen bg-ocean-50 flex items-center justify-center p-4">
      <div className="max-w-sm w-full bg-white rounded-2xl shadow-lg p-8 text-center space-y-4">
        <div className="mx-auto w-14 h-14 rounded-full bg-emerald-100 flex items-center justify-center text-emerald-600">
          <IconCheck />
        </div>
        <div>
          <h2 className="text-lg font-semibold text-slate-900">Profile updated</h2>
          <p className="mt-1 text-sm text-slate-500">Your details have been saved. You're all set.</p>
        </div>
        <button
          type="button"
          onClick={onContinue}
          className="btn-primary w-full"
          autoFocus
        >
          Continue to dashboard
        </button>
      </div>
    </div>
  );
}

// ─── Main component ───────────────────────────────────────────────────────────
export default function ProfileCompletion() {
  const navigate = useNavigate();
  const { user, profile, getUserRole, fetchUserProfile, loading: authLoading } = useAuth();
  const role = getUserRole();
  const { options: degreeOptions } = useDegreePrograms();
  const { options: deptOptions } = useDepartments();

  const [form, setForm] = useState({
    email:                    '',
    first_name:               '',
    last_name:                '',
    degree_program:           '',
    department:               '',
    graduation_year:          '',
    expected_graduation_year: '',
    company_name:             '',
    job_title:                '',
    student_id:               '',
    avatar_file:              null,
    prefill_avatar_url:       null,
  });

  // Hydrated once profile/user loads
  const [hydrated, setHydrated] = useState(false);
  const [previewUrl, setPreviewUrl]   = useState(null);
  const [saving, setSaving]           = useState(false);
  const [done, setDone]               = useState(false);
  const [errors, setErrors]           = useState({});   // per-field
  const [submitError, setSubmitError] = useState('');   // server-level

  // Hydrate form once auth context resolves
  useEffect(() => {
    if (authLoading || hydrated) return;
    setForm({
      email:                    profile?.email  || user?.email  || '',
      first_name:               profile?.first_name  || '',
      last_name:                profile?.last_name   || '',
      degree_program:           profile?.degree_program || profile?.degree || '',
      department:               profile?.department  || '',
      graduation_year:          profile?.graduation_year          ? String(profile.graduation_year)          : '',
      expected_graduation_year: profile?.expected_graduation_year ? String(profile.expected_graduation_year) : '',
      company_name:             profile?.company_name             || '',
      job_title:                profile?.current_job_title || profile?.job_title || '',
      student_id:               profile?.student_id  || '',
      avatar_file:              null,
      prefill_avatar_url:       profile?.avatar_url || null,
    });
    setHydrated(true);
  }, [authLoading, hydrated, profile, user]);

  // ── Required-field set per role ──────────────────────────────────────────
  const required = useMemo(() => {
    const base = ['email', 'first_name', 'last_name', 'degree_program', 'company_name', 'job_title'];
    if (role === 'alumni')  return [...base, 'graduation_year'];
    if (role === 'student') return [...base, 'expected_graduation_year'];
    return base;
  }, [role]);

  const isRequired = useCallback((name) => required.includes(name), [required]);

  // ── onChange ─────────────────────────────────────────────────────────────
  const onChange = useCallback((e) => {
    const { name, value } = e.target;
    setForm((f) => ({ ...f, [name]: value }));
    // Clear per-field error on change
    setErrors((errs) => {
      if (!errs[name]) return errs;
      const next = { ...errs };
      delete next[name];
      return next;
    });
  }, []);

  // ── Validation ────────────────────────────────────────────────────────────
  const validate = useCallback(() => {
    const errs = {};
    const nonEmpty = (v) => v !== undefined && v !== null && String(v).trim() !== '';

    if (!nonEmpty(form.email)) errs.email = 'Email is required.';

    if (!nonEmpty(form.first_name))
      errs.first_name = 'First name is required.';
    else if (!/^[A-Za-z '-]+$/.test(form.first_name.trim()))
      errs.first_name = 'Use letters, spaces, hyphens or apostrophes only.';

    if (!nonEmpty(form.last_name))
      errs.last_name = 'Last name is required.';
    else if (!/^[A-Za-z '-]+$/.test(form.last_name.trim()))
      errs.last_name = 'Use letters, spaces, hyphens or apostrophes only.';

    if (isRequired('graduation_year')) {
      const yr = Number(form.graduation_year);
      if (!yr || yr < 1980 || yr > CURRENT_YEAR + 1)
        errs.graduation_year = `Enter a year between 1980 and ${CURRENT_YEAR + 1}.`;
    }

    if (isRequired('expected_graduation_year')) {
      const yr = Number(form.expected_graduation_year);
      if (!yr || yr < CURRENT_YEAR || yr > CURRENT_YEAR + 10)
        errs.expected_graduation_year = `Enter a year between ${CURRENT_YEAR} and ${CURRENT_YEAR + 10}.`;
    }

    if (!nonEmpty(form.degree_program)) errs.degree_program = 'Select your degree program.';
    if (!nonEmpty(form.company_name))   errs.company_name   = 'Enter your current company.';
    if (!nonEmpty(form.job_title))      errs.job_title      = 'Enter your current position.';

    // Avatar file size guard
    if (form.avatar_file && form.avatar_file.size > 5 * 1024 * 1024)
      errs.avatar_file = 'Image must be smaller than 5 MB.';

    return errs;
  }, [form, isRequired]);

  // ── Upload avatar, return final url ──────────────────────────────────────
  const uploadAvatarIfAny = useCallback(async () => {
    if (!form.avatar_file) return form.prefill_avatar_url || null;
    const { publicUrl } = await AvatarService.uploadAvatar(form.avatar_file);
    return publicUrl || form.prefill_avatar_url || null;
  }, [form.avatar_file, form.prefill_avatar_url]);

  // ── Submit ────────────────────────────────────────────────────────────────
  const onSave = useCallback(async (e) => {
    e.preventDefault();
    setSubmitError('');

    const errs = validate();
    if (Object.keys(errs).length) {
      setErrors(errs);
      // Focus first error field
      const firstKey = Object.keys(errs)[0];
      document.getElementById(firstKey)?.focus();
      return;
    }

    setSaving(true);
    try {
      const avatarUrl = await uploadAvatarIfAny();

      const payload = {
        email:              form.email.trim(),
        first_name:         form.first_name.trim(),
        last_name:          form.last_name.trim(),
        degree_program:     form.degree_program || null,
        degree:             form.degree_program || null,   // keep legacy column in sync
        department:         form.department     || null,
        company_name:       form.company_name.trim()  || null,
        job_title:          form.job_title.trim()      || null,
        current_job_title:  form.job_title.trim()      || null,
        graduation_year:
          (role === 'alumni' && form.graduation_year)
            ? Number(form.graduation_year) : null,
        expected_graduation_year:
          (role === 'student' && form.expected_graduation_year)
            ? Number(form.expected_graduation_year) : (profile?.expected_graduation_year ?? null),
        student_id:
          role === 'student' ? (form.student_id || null) : (profile?.student_id ?? null),
        ...(avatarUrl ? { avatar_url: avatarUrl } : {}),
      };

      const { error: upErr } = await supabase
        .from('profiles')
        .update(payload)
        .eq('id', user?.id);
      if (upErr) throw upErr;

      // Refresh auth context so RequireCompleteProfile gate re-evaluates
      if (user?.id && typeof fetchUserProfile === 'function') {
        try { await fetchUserProfile(user.id, true); } catch (_) { /* non-fatal */ }
      }

      setDone(true);
    } catch (err) {
      let msg = err?.message || 'Failed to save. Please try again.';
      if (/permission|rls|403|401/i.test(msg)) msg = 'Permission error — please sign out and back in.';
      if (/foreign key/i.test(msg))            msg = 'One or more fields have an invalid value. Please check and retry.';
      setSubmitError(msg);
    } finally {
      setSaving(false);
    }
  }, [form, role, profile, user, validate, uploadAvatarIfAny, fetchUserProfile]);

  // ── Auth loading skeleton ─────────────────────────────────────────────────
  if (authLoading || !hydrated) {
    return (
      <div className="min-h-screen bg-ocean-50 flex items-center justify-center p-4">
        <div className="w-full max-w-2xl bg-white rounded-2xl shadow p-8 space-y-6" aria-busy="true" aria-label="Loading profile">
          {/* Header skeleton */}
          <div className="space-y-2">
            <div className="skeleton h-6 w-48 rounded" />
            <div className="skeleton h-4 w-72 rounded" />
          </div>
          {/* Field skeletons */}
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            {Array.from({ length: 6 }).map((_, i) => (
              <div key={i} className="space-y-1">
                <div className="skeleton h-4 w-24 rounded" />
                <div className="skeleton h-10 w-full rounded-lg" />
              </div>
            ))}
          </div>
          <div className="skeleton h-10 w-36 rounded-lg" />
        </div>
      </div>
    );
  }

  if (done) {
    return <SuccessScreen onContinue={() => navigate('/dashboard', { replace: true })} />;
  }

  const firstErrorKey = Object.keys(errors)[0];
  const errorCount = Object.keys(errors).length;

  return (
    <div className="min-h-screen bg-ocean-50 flex items-center justify-center p-4">
      {/* Card */}
      <div className="w-full max-w-2xl bg-white rounded-2xl shadow-lg overflow-hidden">

        {/* ── Header band ───────────────────────────────────────────────── */}
        <div className="bg-ocean-600 px-8 py-6">
          <h1 className="text-xl font-semibold text-white tracking-tight">
            Complete your profile
          </h1>
          <p className="mt-1 text-sm text-ocean-100">
            Fill in the details below so we can verify and activate your account.
          </p>
        </div>

        {/* ── Form body ─────────────────────────────────────────────────── */}
        <form
          onSubmit={onSave}
          noValidate
          aria-label="Profile completion form"
          className="px-8 py-8 space-y-6"
        >
          {/* Summary error banner */}
          {errorCount > 0 && (
            <div
              role="alert"
              aria-live="assertive"
              className="flex gap-3 rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700"
            >
              <IconAlert />
              <span>
                {errorCount === 1
                  ? `1 field needs attention — `
                  : `${errorCount} fields need attention — `}
                <button
                  type="button"
                  className="underline font-medium hover:text-red-900 transition-colors"
                  onClick={() => document.getElementById(firstErrorKey)?.focus()}
                >
                  jump to first error
                </button>
              </span>
            </div>
          )}

          {/* Server error */}
          {submitError && (
            <div role="alert" aria-live="assertive" className="flex gap-3 rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">
              <IconAlert />
              <span>{submitError}</span>
            </div>
          )}

          {/* ── Section: Identity ──────────────────────────────────────── */}
          <fieldset className="space-y-4">
            <legend className="text-sm font-semibold text-slate-500 uppercase tracking-wide pb-1 border-b border-slate-100 w-full">
              Identity
            </legend>

            <Field
              label="Email"
              name="email"
              type="email"
              value={form.email}
              onChange={onChange}
              required={isRequired('email')}
              error={errors.email}
              readOnly
              autoComplete="email"
              helpText="Your sign-in email — this cannot be changed here."
            />

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <Field
                label="First name"
                name="first_name"
                value={form.first_name}
                onChange={onChange}
                placeholder="e.g. Arjun"
                required={isRequired('first_name')}
                error={errors.first_name}
                autoComplete="given-name"
              />
              <Field
                label="Last name"
                name="last_name"
                value={form.last_name}
                onChange={onChange}
                placeholder="e.g. Sharma"
                required={isRequired('last_name')}
                error={errors.last_name}
                autoComplete="family-name"
              />
            </div>
          </fieldset>

          {/* ── Section: Academic ──────────────────────────────────────── */}
          <fieldset className="space-y-4">
            <legend className="text-sm font-semibold text-slate-500 uppercase tracking-wide pb-1 border-b border-slate-100 w-full">
              Academic
            </legend>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <SelectField
                label="Degree program"
                name="degree_program"
                value={form.degree_program}
                onChange={onChange}
                options={degreeOptions}
                required={isRequired('degree_program')}
                error={errors.degree_program}
                placeholder="Select degree"
              />
              <SelectField
                label="Department"
                name="department"
                value={form.department}
                onChange={onChange}
                options={deptOptions}
                required={isRequired('department')}
                error={errors.department}
                placeholder="Select department"
              />
            </div>

            {/* Graduation year — alumni only */}
            {(role === 'alumni' || !role) && (
              <Field
                label="Graduation year"
                name="graduation_year"
                type="number"
                value={form.graduation_year}
                onChange={onChange}
                placeholder={String(CURRENT_YEAR - 2)}
                required={isRequired('graduation_year')}
                error={errors.graduation_year}
                min={1980}
                max={CURRENT_YEAR + 1}
              />
            )}

            {/* Expected graduation year — students only */}
            {role === 'student' && (
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                <Field
                  label="Expected graduation year"
                  name="expected_graduation_year"
                  type="number"
                  value={form.expected_graduation_year}
                  onChange={onChange}
                  placeholder={String(CURRENT_YEAR + 1)}
                  required={isRequired('expected_graduation_year')}
                  error={errors.expected_graduation_year}
                  min={CURRENT_YEAR}
                  max={CURRENT_YEAR + 10}
                />
                <Field
                  label="Student ID"
                  name="student_id"
                  value={form.student_id}
                  onChange={onChange}
                  placeholder="e.g. IMU-2024-001"
                  required={isRequired('student_id')}
                  error={errors.student_id}
                  autoComplete="off"
                />
              </div>
            )}
          </fieldset>

          {/* ── Section: Professional ─────────────────────────────────── */}
          <fieldset className="space-y-4">
            <legend className="text-sm font-semibold text-slate-500 uppercase tracking-wide pb-1 border-b border-slate-100 w-full">
              Professional
            </legend>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <Field
                label="Current company"
                name="company_name"
                value={form.company_name}
                onChange={onChange}
                placeholder="e.g. Maersk"
                required={isRequired('company_name')}
                error={errors.company_name}
                autoComplete="organization"
              />
              <Field
                label="Current position"
                name="job_title"
                value={form.job_title}
                onChange={onChange}
                placeholder="e.g. Chief Officer"
                required={isRequired('job_title')}
                error={errors.job_title}
                autoComplete="organization-title"
              />
            </div>
          </fieldset>

          {/* ── Section: Photo ────────────────────────────────────────── */}
          <fieldset className="space-y-4">
            <legend className="text-sm font-semibold text-slate-500 uppercase tracking-wide pb-1 border-b border-slate-100 w-full">
              Photo
            </legend>

            <AvatarPicker
              prefillUrl={form.prefill_avatar_url}
              previewUrl={previewUrl}
              onFileChange={(file) => {
                setForm((f) => ({ ...f, avatar_file: file }));
                setPreviewUrl(URL.createObjectURL(file));
                setErrors((errs) => {
                  const next = { ...errs };
                  delete next.avatar_file;
                  return next;
                });
              }}
              onPreviewClear={() => {
                setForm((f) => ({ ...f, avatar_file: null }));
                setPreviewUrl(null);
              }}
            />
            {errors.avatar_file && (
              <p className="form-error" role="alert">
                <IconAlert />
                {errors.avatar_file}
              </p>
            )}
          </fieldset>

          {/* ── Actions ───────────────────────────────────────────────── */}
          <div className="flex items-center justify-between gap-3 pt-4 mt-2 border-t border-slate-100">
            <p className="text-xs text-slate-400">
              Fields marked <span className="text-red-500">*</span> are required.
            </p>
            <button
              type="submit"
              disabled={saving}
              className="btn-primary min-w-[10rem] justify-center"
              aria-busy={saving}
            >
              {saving ? (
                <>
                  <IconSpinner className="w-4 h-4" />
                  <span>Saving…</span>
                </>
              ) : (
                'Save and continue'
              )}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
