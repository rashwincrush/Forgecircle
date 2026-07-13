import { useState, useMemo } from 'react';
import PropTypes from 'prop-types';
import { Box, TextField, Button, Alert } from '@mui/material';
import { supabase } from '../../utils/supabase';
import { validatePassword } from '../../utils/passwordPolicy';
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

      setOk(isOAuthOnly ? 'Password has been set.' : 'Password changed successfully.');
      setCurrent(''); setNext(''); setConfirm('');
      profileAnalytics.passwordChanged(isOAuthOnly);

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
    <Box component="form" onSubmit={handleSubmit} sx={{ maxWidth: 420 }}>
      {!isOAuthOnly && (
        <TextField
          type="password" label="Current password" fullWidth margin="normal"
          value={current} onChange={e => setCurrent(e.target.value)}
          inputProps={{ 'data-testid': 'security-current-password', 'aria-label': 'Current password' }}
          required
        />
      )}
      <TextField
        type="password" label={isOAuthOnly ? 'New password' : 'New password'} fullWidth margin="normal"
        value={next} onChange={e => setNext(e.target.value)}
        inputProps={{ 'data-testid': 'security-new-password', 'aria-label': 'New password' }}
        required
      />
      <TextField
        type="password" label="Confirm new password" fullWidth margin="normal"
        value={confirm} onChange={e => setConfirm(e.target.value)}
        inputProps={{ 'data-testid': 'security-confirm-password', 'aria-label': 'Confirm new password' }}
        required
      />
      {error && <Alert severity="error" sx={{ mt: 1 }}>{error}</Alert>}
      {ok && <Alert severity="success" sx={{ mt: 1 }}>{ok}</Alert>}
      {!isOAuthOnly && (
        <div className="rounded-lg bg-amber-50 border border-amber-200 p-3 text-sm text-amber-800 mb-4" role="note">
          ⚠️ For security, you'll be signed out after changing your password. You'll need to log in again with your new password.
        </div>
      )}
      <Button type="submit" variant="contained" sx={{ mt: 2 }} disabled={loading} data-testid="security-password-submit">
        {isOAuthOnly ? 'Set Password' : 'Change Password'}
      </Button>
    </Box>
  );
}

SecurityPasswordForm.propTypes = {
  user: PropTypes.object,
  providers: PropTypes.arrayOf(PropTypes.string),
};
