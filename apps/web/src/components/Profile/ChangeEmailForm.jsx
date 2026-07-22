import { useState } from 'react';
import PropTypes from 'prop-types';
import { supabase } from '../../utils/supabase';
import { profileAnalytics } from '../../utils/profileAnalytics';

export default function ChangeEmailForm({ currentEmail }) {
  const [newEmail, setNewEmail] = useState('');
  const [error, setError] = useState('');
  const [success, setSuccess] = useState('');
  const [loading, setLoading] = useState(false);

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError('');
    setSuccess('');

    const trimmed = (newEmail || '').trim();
    if (!trimmed || trimmed === currentEmail) {
      setError('Please enter a different email address.');
      return;
    }

    setLoading(true);
    try {
      const { error: updateError } = await supabase.auth.updateUser({ email: trimmed });
      if (updateError) throw updateError;

      // Log to security_events for audit trail
      const { data: { user } = {} } = await supabase.auth.getUser();
      if (user) {
        await supabase.from('security_events').insert({
          event_type: 'email_change_requested',
          severity: 'high',
          user_id: user.id,
          details: { old_email: currentEmail, new_email: trimmed },
          user_agent: navigator.userAgent,
        }).catch(() => {}); // non-blocking
      }

      setSuccess('Confirmation emails sent. Please check both your old and new email to confirm the change. For security, you will be signed out after confirming.');
      setNewEmail('');
      profileAnalytics.emailChanged();
      // Invalidate all sessions after email change confirmation for security
      // The actual sign-out happens once the email change is confirmed by both addresses,
      // but we proactively sign out the current session to prevent session hijacking
      setTimeout(async () => {
        try {
          await supabase.auth.signOut({ scope: 'global' });
        } catch {
          // Silent fail — Supabase will handle session invalidation server-side
        }
      }, 3000); // 3s delay so user can read the success message
    } catch (err) {
      setError(err.message || 'Failed to update email.');
    } finally {
      setLoading(false);
    }
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-4">
      <div>
        <label htmlFor="new-email" className="block text-sm font-medium text-[var(--fc-text-body)] mb-1.5">
          New Email Address
        </label>
        <input
          id="new-email"
          type="email"
          value={newEmail}
          onChange={(e) => setNewEmail(e.target.value)}
          placeholder={currentEmail}
          disabled={loading}
          className="w-full rounded-2xl border border-[var(--fc-border)] bg-[var(--fc-surface)] px-4 py-3 text-sm text-[var(--fc-text-heading)] placeholder-[var(--fc-text-light)] shadow-sm focus:border-[var(--fc-primary)] focus:outline-none focus:ring-4 focus:ring-[rgba(65,101,225,0.12)] min-h-[44px]"
        />
      </div>

      {error && (
        <p className="text-sm text-red-600" role="alert">{error}</p>
      )}

      {success && (
        <p className="text-sm text-green-600" role="status">{success}</p>
      )}

      <button
        type="submit"
        disabled={loading}
        className="fc-btn-primary inline-flex items-center justify-center gap-2 px-5 py-2.5 text-sm min-h-[44px] disabled:opacity-50 disabled:cursor-not-allowed"
      >
        {loading ? 'Sending…' : 'Change Email'}
      </button>
    </form>
  );
}

ChangeEmailForm.propTypes = {
  currentEmail: PropTypes.string.isRequired,
};
