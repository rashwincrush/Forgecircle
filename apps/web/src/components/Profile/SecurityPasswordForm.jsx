import { useState, useMemo } from 'react';
import PropTypes from 'prop-types';
import { supabase } from '../../utils/supabase';
import { validatePassword, checkPasswordBreach } from '../../utils/passwordPolicy';
import { log } from '../../utils/log';
import { profileAnalytics } from '../../utils/profileAnalytics';

export default function SecurityPasswordForm({ user, providers = [] }) {
  const isOAuthOnly = useMemo(() => {
    const p = (providers || user?.app_metadata?.providers || []);
    const hasEmailPassword = p.includes('email');
    const hasOAuth = p.some(x => x !== 'email');
    return hasOAuth && !hasEmailPassword; // show "Set password" variant
  }, [providers, user]);

  const [current, setCurrent] = useState('');
  const [next, setNext] = useState('');
  const [confirm, setConfirm] = useState('');
  const [error, setError] = useState('');
  const [ok, setOk] = useState('');
  const [loading, setLoading] = useState(false);

  const handleSubmit = async e => {
    e.preventDefault();
    setError(''); setOk('');

    // Basic matches
    if (next !== confirm) return setError('New passwords do not match.');
    const policy = validatePassword(next, user?.email);
    if (!policy.ok) return setError(policy.message);

    // Check if password has been found in known data breaches
    const breach = await checkPasswordBreach(next);
    if (breach.breached) {
      return setError(`This password has been found in ${breach.count.toLocaleString()} known data breaches. Please choose a different password.`);
    }

    // P3-SEC: Check password history to prevent reuse of recent passwords
    try {
      const encoder = new TextEncoder();
      const hashBuffer = await crypto.subtle.digest('SHA-256', encoder.encode(next));
      const passwordHash = Array.from(new Uint8Array(hashBuffer))
        .map(b => b.toString(16).padStart(2, '0')).join('');
      const { data: isNotInHistory, error: histError } = await supabase.rpc('check_password_history', {
        p_password_hash: passwordHash,
      });
      if (!histError && isNotInHistory === false) {
        return setError('This password was used recently. Please choose a different password.');
      }
    } catch (histErr) {
      // Non-blocking — don't fail password change if history check fails
      log('password-history-check', histErr);
    }

    setLoading(true);
    try {
      // If the user has a password, re-authenticate to be safe
      if (!isOAuthOnly) {
        const email = user?.email;
        const { error: reauthErr } = await supabase.auth.signInWithPassword({ email, password: current });
        if (reauthErr) throw new Error('Current password is incorrect.');
      }

      const { error: updErr } = await supabase.auth.updateUser({ password: next });
      if (updErr) throw updErr;

      // Log to security_events for audit trail
      await supabase.from('security_events').insert({
        event_type: isOAuthOnly ? 'password_set' : 'password_changed',
        severity: 'high',
        user_id: user.id,
        details: { method: isOAuthOnly ? 'oauth_set' : 'password_change' },
        user_agent: navigator.userAgent,
      }).catch(() => {}); // non-blocking — don't fail the flow if logging fails

      setOk(isOAuthOnly ? 'Password has been set.' : 'Password changed successfully.');
      setCurrent(''); setNext(''); setConfirm('');
      profileAnalytics.passwordChanged(isOAuthOnly);

      // P3-SEC: Record password in history for future reuse checks
      try {
        const encoder = new TextEncoder();
        const hashBuffer = await crypto.subtle.digest('SHA-256', encoder.encode(next));
        const passwordHash = Array.from(new Uint8Array(hashBuffer))
          .map(b => b.toString(16).padStart(2, '0')).join('');
        await supabase.rpc('record_password_history', { p_password_hash: passwordHash });
      } catch (histErr) {
        log('password-history-record', histErr);
      }

      // Sign out after password change for security (optional)
      if (!isOAuthOnly) {
        await supabase.auth.signOut();
      }
    } catch (err) {
      log('password-change', err);
      setError(err.message || 'Could not update password.');
      profileAnalytics.passwordChangeFailed(err.message || 'Unknown error');
    } finally {
      setLoading(false);
    }
  };

  return (
    <form onSubmit={handleSubmit} className="max-w-md space-y-4">
      {!isOAuthOnly && (
        <div>
          <label htmlFor="security-current-password" className="block text-sm font-medium text-slate-700 mb-1">
            Current password
          </label>
          <input
            id="security-current-password"
            type="password"
            value={current}
            onChange={e => setCurrent(e.target.value)}
            data-testid="security-current-password"
            aria-label="Current password"
            required
            className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
          />
        </div>
      )}
      <div>
        <label htmlFor="security-new-password" className="block text-sm font-medium text-slate-700 mb-1">
          New password
        </label>
        <input
          id="security-new-password"
          type="password"
          value={next}
          onChange={e => setNext(e.target.value)}
          data-testid="security-new-password"
          aria-label="New password"
          required
          className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
        />
      </div>
      <div>
        <label htmlFor="security-confirm-password" className="block text-sm font-medium text-slate-700 mb-1">
          Confirm new password
        </label>
        <input
          id="security-confirm-password"
          type="password"
          value={confirm}
          onChange={e => setConfirm(e.target.value)}
          data-testid="security-confirm-password"
          aria-label="Confirm new password"
          required
          className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500 outline-none"
        />
      </div>
      {error && (
        <div className="rounded-lg bg-red-50 border border-red-200 p-3 text-sm text-red-700" role="alert">
          {error}
        </div>
      )}
      {ok && (
        <div className="rounded-lg bg-green-50 border border-green-200 p-3 text-sm text-green-700" role="alert">
          {ok}
        </div>
      )}
      {!isOAuthOnly && (
        <div className="rounded-lg bg-amber-50 border border-amber-200 p-3 text-sm text-amber-800" role="note">
          ⚠️ For security, you'll be signed out after changing your password. You'll need to log in again with your new password.
        </div>
      )}
      <button
        type="submit"
        disabled={loading}
        data-testid="security-password-submit"
        className="rounded-lg bg-ocean-600 px-4 py-2 text-sm font-medium text-white hover:bg-ocean-700 disabled:opacity-50 disabled:cursor-not-allowed transition-colors"
      >
        {isOAuthOnly ? 'Set Password' : 'Change Password'}
      </button>
    </form>
  );
}

SecurityPasswordForm.propTypes = {
  user: PropTypes.object,
  providers: PropTypes.arrayOf(PropTypes.string),
};
