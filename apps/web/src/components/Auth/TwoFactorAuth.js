import React, { useState, useEffect, useCallback } from 'react';
import {
  ShieldCheckIcon,
  QrCodeIcon,
  CheckCircleIcon,
  ExclamationTriangleIcon,
} from '@heroicons/react/24/outline';
import { QRCodeSVG } from 'qrcode.react';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import logger from '../../utils/logger';
import toast from 'react-hot-toast';

// Generate a base32-encoded random secret for TOTP
function generateBase32Secret(length = 20) {
  const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  const bytes = new Uint8Array(length);
  crypto.getRandomValues(bytes);
  let secret = '';
  for (let i = 0; i < length; i++) {
    secret += chars[bytes[i] % 32];
  }
  return secret;
}

// Generate a TOTP code from a base32 secret (RFC 6238)
async function generateTOTP(secretBase32, period = 30, digits = 6) {
  const time = Math.floor(Date.now() / 1000);
  const counter = Math.floor(time / period);
  const buffer = new ArrayBuffer(8);
  const view = new DataView(buffer);
  view.setUint32(0, Math.floor(counter / 0x100000000));
  view.setUint32(4, counter & 0xFFFFFFFF);

  // Decode base32 secret to bytes
  const keyBytes = base32ToBytes(secretBase32);
  const key = await crypto.subtle.importKey(
    'raw',
    keyBytes,
    { name: 'HMAC', hash: 'SHA-1' },
    false,
    ['sign']
  );
  const hmac = new Uint8Array(await crypto.subtle.sign('HMAC', key, buffer));
  const offset = hmac[hmac.length - 1] & 0x0f;
  const code =
    ((hmac[offset] & 0x7f) << 24) |
    ((hmac[offset + 1] & 0xff) << 16) |
    ((hmac[offset + 2] & 0xff) << 8) |
    (hmac[offset + 3] & 0xff);
  return (code % 10 ** digits).toString().padStart(digits, '0');
}

function base32ToBytes(base32) {
  const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  const lookup = {};
  for (let i = 0; i < chars.length; i++) lookup[chars[i]] = i;
  const clean = base32.replace(/=+$/, '').toUpperCase();
  const bytes = [];
  let buffer = 0;
  let bitsLeft = 0;
  for (const c of clean) {
    if (!(c in lookup)) continue;
    buffer = (buffer << 5) | lookup[c];
    bitsLeft += 5;
    if (bitsLeft >= 8) {
      bytes.push((buffer >> (bitsLeft - 8)) & 0xff);
      bitsLeft -= 8;
    }
  }
  return new Uint8Array(bytes);
}

function generateBackupCodes(count = 8) {
  const codes = [];
  for (let i = 0; i < count; i++) {
    const bytes = new Uint8Array(6);
    crypto.getRandomValues(bytes);
    const hex = Array.from(bytes).map(b => b.toString(16).padStart(2, '0')).join('');
    codes.push(`${hex.slice(0, 4)}-${hex.slice(4, 8)}-${hex.slice(8, 12)}`);
  }
  return codes;
}

const TwoFactorAuth = () => {
  const { user } = useAuth();
  const [loading, setLoading] = useState(true);
  const [enabled, setEnabled] = useState(false);
  const [enrolling, setEnrolling] = useState(false);
  const [secret, setSecret] = useState('');
  const [qrUrl, setQrUrl] = useState('');
  const [verifyCode, setVerifyCode] = useState('');
  const [verifying, setVerifying] = useState(false);
  const [error, setError] = useState('');
  const [backupCodes, setBackupCodes] = useState([]);
  const [showBackupCodes, setShowBackupCodes] = useState(false);
  const [disabling, setDisabling] = useState(false);
  const [showDisableConfirm, setShowDisableConfirm] = useState(false);
  const [reauthPassword, setReauthPassword] = useState('');

  const checkStatus = useCallback(async () => {
    if (!user?.id) { setLoading(false); return; }
    try {
      const { data, error } = await supabase
        .from('user_2fa_settings')
        .select('is_enabled, backup_codes')
        .eq('user_id', user.id)
        .maybeSingle();
      if (error) throw error;
      setEnabled(data?.is_enabled || false);
      if (data?.backup_codes?.length) setBackupCodes(data.backup_codes);
    } catch (err) {
      logger.error('2FA status check failed:', err);
    } finally {
      setLoading(false);
    }
  }, [user?.id]);

  useEffect(() => {
    checkStatus();
  }, [checkStatus]);

  const startEnrollment = () => {
    const newSecret = generateBase32Secret();
    setSecret(newSecret);
    const issuer = encodeURIComponent('ForgeCircle');
    const account = encodeURIComponent(user?.email || 'user');
    setQrUrl(`otpauth://totp/${issuer}:${account}?secret=${newSecret}&issuer=${issuer}&algorithm=SHA1&digits=6&period=30`);
    setEnrolling(true);
    setError('');
    setVerifyCode('');
  };

  const handleVerify = async (e) => {
    e.preventDefault();
    if (!verifyCode || verifyCode.length !== 6) {
      setError('Please enter the 6-digit code from your authenticator app.');
      return;
    }
    setVerifying(true);
    setError('');
    try {
      const expectedCode = await generateTOTP(secret);
      if (verifyCode !== expectedCode) {
        setError('Invalid verification code. Please try again.');
        setVerifying(false);
        return;
      }

      const codes = generateBackupCodes();
      const { error: upsertError } = await supabase
        .from('user_2fa_settings')
        .upsert({
          user_id: user.id,
          totp_secret: secret,
          is_enabled: true,
          backup_codes: codes,
          enabled_at: new Date().toISOString(),
        }, { onConflict: 'user_id' });

      if (upsertError) throw upsertError;

      setEnabled(true);
      setBackupCodes(codes);
      setShowBackupCodes(true);
      setEnrolling(false);
      setSecret('');
      setQrUrl('');
      setVerifyCode('');
      toast.success('Two-factor authentication enabled!');
    } catch (err) {
      logger.error('2FA verification failed:', err);
      setError(err.message || 'Failed to enable 2FA.');
    } finally {
      setVerifying(false);
    }
  };

  const handleDisable = async () => {
    // Require password re-authentication before disabling 2FA
    if (!reauthPassword) {
      setError('Please enter your password to disable 2FA.');
      return;
    }
    setDisabling(true);
    setError('');
    try {
      // Verify password by re-authenticating
      const { error: reauthError } = await supabase.auth.signInWithPassword({
        email: user.email,
        password: reauthPassword,
      });
      if (reauthError) {
        setError('Password verification failed. Please try again.');
        setDisabling(false);
        return;
      }

      const { error: deleteError } = await supabase
        .from('user_2fa_settings')
        .delete()
        .eq('user_id', user.id);
      if (deleteError) throw deleteError;
      setEnabled(false);
      setBackupCodes([]);
      setShowBackupCodes(false);
      setShowDisableConfirm(false);
      setReauthPassword('');
      toast.success('Two-factor authentication disabled. You will be signed out for security.');
      // Invalidate all sessions after 2FA disable to force re-authentication
      setTimeout(async () => {
        try {
          await supabase.auth.signOut({ scope: 'global' });
        } catch {
          // Silent fail
        }
      }, 2000);
    } catch (err) {
      logger.error('2FA disable failed:', err);
      toast.error('Failed to disable 2FA: ' + (err.message || 'Unknown error'));
    } finally {
      setDisabling(false);
    }
  };

  if (loading) {
    return (
      <div className="max-w-3xl mx-auto p-6 bg-white rounded-lg shadow-md animate-pulse">
        <div className="h-8 bg-gray-200 rounded w-1/3 mb-4"></div>
        <div className="h-4 bg-gray-200 rounded w-full mb-2"></div>
        <div className="h-4 bg-gray-200 rounded w-2/3"></div>
      </div>
    );
  }

  return (
    <div className="max-w-3xl mx-auto p-6 bg-white rounded-lg shadow-md">
      <div className="flex items-center justify-between mb-6">
        <h2 className="text-2xl font-bold text-gray-800 flex items-center">
          <ShieldCheckIcon className="w-6 h-6 mr-2 text-[var(--fc-primary)]" />
          Two-Factor Authentication
        </h2>
        {enabled ? (
          <span className="px-3 py-1 text-sm font-medium bg-green-100 text-green-700 rounded-full flex items-center gap-1">
            <CheckCircleIcon className="w-4 h-4" /> Enabled
          </span>
        ) : (
          <span className="px-3 py-1 text-sm font-medium bg-gray-100 text-gray-500 rounded-full">
            Not Enabled
          </span>
        )}
      </div>

      <div className="mb-6 p-4 bg-gray-50 rounded-md">
        <h3 className="text-lg font-medium text-gray-800 mb-2">What is Two-Factor Authentication?</h3>
        <p className="text-gray-600">
          Two-factor authentication adds an extra layer of security to your account. In addition to your password,
          you'll need to enter a verification code from your authenticator app when signing in.
        </p>
      </div>

      {error && (
        <div className="mb-4 p-3 bg-red-50 border border-red-200 rounded-md">
          <p className="text-sm text-red-700 flex items-center gap-2">
            <ExclamationTriangleIcon className="w-4 h-4 flex-shrink-0" />
            {error}
          </p>
        </div>
      )}

      {/* Enabled state */}
      {enabled && !enrolling && (
        <div className="space-y-4">
          <div className="p-4 bg-green-50 border border-green-200 rounded-md">
            <p className="text-sm text-green-700">
              Two-factor authentication is active. You will need a verification code from your authenticator app to sign in.
            </p>
          </div>

          {showBackupCodes && backupCodes.length > 0 && (
            <div className="p-4 bg-yellow-50 border border-yellow-200 rounded-md">
              <h4 className="text-sm font-semibold text-yellow-900 mb-2">Save your backup codes</h4>
              <p className="text-xs text-yellow-800 mb-3">
                Store these codes in a safe place. Each can be used once if you lose access to your authenticator app.
              </p>
              <div className="grid grid-cols-2 gap-2 font-mono text-sm">
                {backupCodes.map((code, i) => (
                  <div key={i} className="px-2 py-1 bg-white rounded border border-yellow-300">{code}</div>
                ))}
              </div>
              <button
                onClick={() => setShowBackupCodes(false)}
                className="mt-3 text-xs text-yellow-700 underline hover:text-yellow-900"
              >
                I've saved these codes
              </button>
            </div>
          )}

          <button
            onClick={() => setShowDisableConfirm(true)}
            disabled={disabling}
            className="px-5 py-2.5 rounded-2xl border-2 border-red-600 text-red-600 text-sm font-semibold hover:bg-red-600 hover:text-white transition-colors min-h-[44px] disabled:opacity-50"
          >
            {disabling ? 'Disabling…' : 'Disable 2FA'}
          </button>
        </div>
      )}

      {/* Disable 2FA confirmation — requires password re-authentication */}
      {showDisableConfirm && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50">
          <div className="bg-white rounded-2xl p-6 max-w-md w-full mx-4 space-y-4">
            <h3 className="text-lg font-semibold text-gray-900">Disable Two-Factor Authentication</h3>
            <p className="text-sm text-gray-600">
              For security, please enter your password to confirm. After disabling, you will be signed out.
            </p>
            <input
              type="password"
              value={reauthPassword}
              onChange={(e) => setReauthPassword(e.target.value)}
              placeholder="Enter your password"
              className="w-full px-4 py-2.5 rounded-xl border border-gray-300 focus:border-red-500 focus:ring-1 focus:ring-red-500 text-sm"
              autoFocus
            />
            <div className="flex gap-3 justify-end">
              <button
                onClick={() => { setShowDisableConfirm(false); setReauthPassword(''); setError(''); }}
                className="px-4 py-2 rounded-xl border border-gray-300 text-gray-700 text-sm font-medium hover:bg-gray-50"
              >
                Cancel
              </button>
              <button
                onClick={handleDisable}
                disabled={disabling || !reauthPassword}
                className="px-4 py-2 rounded-xl bg-red-600 text-white text-sm font-semibold hover:bg-red-700 disabled:opacity-50"
              >
                {disabling ? 'Disabling…' : 'Confirm Disable'}
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Not enabled — enrollment flow */}
      {!enabled && !enrolling && (
        <div className="space-y-4">
          <div className="p-4 bg-blue-50 border border-blue-200 rounded-md">
            <p className="text-blue-700">
              Protect your account with an authenticator app like Google Authenticator, Authy, or 1Password.
            </p>
          </div>
          <button
            onClick={startEnrollment}
            className="fc-btn-primary inline-flex items-center gap-2 px-5 py-2.5 text-sm min-h-[44px]"
          >
            <QrCodeIcon className="w-4 h-4" />
            Enable Two-Factor Authentication
          </button>
        </div>
      )}

      {/* Enrollment step — show QR + verify */}
      {!enabled && enrolling && (
        <div className="space-y-6">
          <div className="text-center">
            <h3 className="text-lg font-semibold text-gray-800 mb-2">Step 1: Scan QR Code</h3>
            <p className="text-sm text-gray-600 mb-4">
              Open your authenticator app and scan this QR code, or enter the secret manually.
            </p>
            <div className="inline-block p-4 bg-white border-2 border-gray-200 rounded-lg">
              {qrUrl && <QRCodeSVG value={qrUrl} size={200} includeMargin={true} />}
            </div>
            <div className="mt-3">
              <p className="text-xs text-gray-500 mb-1">Or enter this secret manually:</p>
              <code className="px-3 py-1.5 bg-gray-100 rounded text-sm font-mono break-all">{secret}</code>
            </div>
          </div>

          <form onSubmit={handleVerify} className="space-y-4">
            <div>
              <h3 className="text-lg font-semibold text-gray-800 mb-2">Step 2: Enter Verification Code</h3>
              <p className="text-sm text-gray-600 mb-3">
                Enter the 6-digit code shown in your authenticator app.
              </p>
              <input
                type="text"
                inputMode="numeric"
                pattern="[0-9]{6}"
                maxLength={6}
                value={verifyCode}
                onChange={(e) => setVerifyCode(e.target.value.replace(/\D/g, ''))}
                placeholder="000000"
                disabled={verifying}
                className="w-full max-w-xs rounded-2xl border border-[var(--fc-border)] bg-[var(--fc-surface)] px-4 py-3 text-2xl font-mono text-center tracking-widest text-[var(--fc-text-heading)] shadow-sm focus:border-[var(--fc-primary)] focus:outline-none focus:ring-4 focus:ring-[rgba(65,101,225,0.12)] min-h-[44px]"
              />
            </div>

            <div className="flex gap-3">
              <button
                type="submit"
                disabled={verifying || verifyCode.length !== 6}
                className="fc-btn-primary inline-flex items-center justify-center gap-2 px-5 py-2.5 text-sm min-h-[44px] disabled:opacity-50"
              >
                {verifying ? 'Verifying…' : 'Verify & Enable'}
              </button>
              <button
                type="button"
                onClick={() => { setEnrolling(false); setSecret(''); setQrUrl(''); setVerifyCode(''); setError(''); }}
                className="fc-btn-secondary inline-flex items-center justify-center gap-2 px-5 py-2.5 text-sm min-h-[44px]"
              >
                Cancel
              </button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
};

export default TwoFactorAuth;
