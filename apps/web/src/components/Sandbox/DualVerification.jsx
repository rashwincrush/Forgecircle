/**
 * DualVerification — Step 3 of the Explore ForgeCircle sandbox flow.
 *
 * Email OTP verification via Supabase Auth.
 *
 * Flow:
 *   1. User clicks "Send code" → Supabase sends a 6-digit OTP to their email
 *   2. User enters the code → Supabase verifies it
 *   3. On success, start_sandbox_session is called
 *
 * SMS and WhatsApp methods are disabled for now — email only.
 */

import React, { useState, useEffect } from 'react';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';

export default function DualVerification({ leadData, onVerified, onBack }) {
  const [code, setCode] = useState('');
  const [codeSent, setCodeSent] = useState(false);
  const [verified, setVerified] = useState(false);
  const [verifying, setVerifying] = useState(false);
  const [sendingCode, setSendingCode] = useState(false);
  const [startingSession, setStartingSession] = useState(false);
  const [error, setError] = useState(null);
  const [resendCooldown, setResendCooldown] = useState(0);

  // Resend cooldown timer
  useEffect(() => {
    if (resendCooldown <= 0) return;
    const timer = setTimeout(() => setResendCooldown((c) => c - 1), 1000);
    return () => clearTimeout(timer);
  }, [resendCooldown]);

  // Send OTP code via email
  const handleSendCode = async () => {
    setSendingCode(true);
    setError(null);
    try {
      const { error: otpError } = await supabase.auth.signInWithOtp({
        email: leadData.email,
        options: {
          shouldCreateUser: true,
          data: { sandbox_lead_id: leadData.leadId, sandbox_flow: true },
        },
      });
      if (otpError) {
        logger.warn('Email OTP send failed:', otpError);
        throw otpError;
      }
      setCodeSent(true);
      setResendCooldown(30);
      logger.info('OTP sent via email for sandbox lead', { leadId: leadData.leadId });
    } catch (err) {
      logger.error('Send email OTP failed:', err);
      setError(
        err.message?.includes('rate limit') || err.message?.includes('too many')
          ? 'Too many code requests. Please wait a minute before trying again.'
          : err.message || 'Failed to send verification code. Please try again.'
      );
    } finally {
      setSendingCode(false);
    }
  };

  // Verify the entered code
  const handleVerify = async () => {
    if (!code || code.length < 6) return;
    setVerifying(true);
    setError(null);
    try {
      const { error: verifyError } = await supabase.auth.verifyOtp({
        email: leadData.email,
        token: code,
        type: 'email',
      });
      if (verifyError) throw verifyError;
      setVerified(true);
      logger.info('Email verified for sandbox lead', { leadId: leadData.leadId });
    } catch (err) {
      logger.error('Email verification failed:', err);
      setError(err.message || 'Invalid code. Please try again.');
    } finally {
      setVerifying(false);
    }
  };

  // Start the sandbox session after verification
  const handleStartSession = async () => {
    setStartingSession(true);
    setError(null);
    try {
      // Mark lead as email-verified in the database
      const { error: updateError } = await supabase.rpc('update_sandbox_lead_verification', {
        p_lead_id: leadData.leadId,
        p_email_verified: true,
        p_phone_verified: false,
        p_whatsapp_verified: false,
      });
      if (updateError) {
        logger.error('Failed to update lead verification status:', updateError);
        setError('Failed to record verification. Please try again.');
        return;
      }

      // Start the sandbox session
      const { data: sessionData, error: sessionError } = await supabase.rpc(
        'start_sandbox_session',
        {
          p_lead_id: leadData.leadId,
          p_discipline: leadData.discipline,
        }
      );
      if (sessionError) throw sessionError;

      logger.info('Sandbox session started', sessionData);
      onVerified(sessionData);
    } catch (err) {
      logger.error('Failed to start sandbox session:', err);
      setError(err.message || 'Failed to start sandbox session. Please try again.');
    } finally {
      setStartingSession(false);
    }
  };

  return (
    <div className="rounded-2xl border border-gray-200 bg-white p-8 shadow-lg">
      <button
        onClick={onBack}
        className="text-sm text-gray-500 hover:text-gray-700 mb-4 flex items-center gap-1"
      >
        ← Back to form
      </button>

      <h2 className="text-2xl font-bold text-gray-900 mb-2">Verify Your Email</h2>
      <p className="text-gray-600 mb-6">
        We'll send a 6-digit verification code to your institutional email.
        This confirms you're from a real educational institution.
      </p>

      {/* Email being verified */}
      <div className="rounded-lg border border-blue-200 bg-blue-50 px-4 py-3 mb-6">
        <div className="flex items-center gap-2">
          <span className="text-lg">📧</span>
          <div>
            <p className="text-sm font-semibold text-blue-900">Verification email</p>
            <p className="text-sm text-blue-700">
              Code will be sent to{' '}
              <code className="bg-blue-100 px-1.5 py-0.5 rounded text-sm">{leadData.email}</code>
            </p>
          </div>
        </div>
      </div>

      {/* Code Input Section */}
      {!verified ? (
        <div className="space-y-4">
          {/* Send code button (if not yet sent) */}
          {!codeSent ? (
            <div>
              <button
                onClick={handleSendCode}
                disabled={sendingCode}
                className="w-full rounded-xl bg-blue-600 px-4 py-3 text-sm font-semibold text-white hover:bg-blue-700 disabled:opacity-50 disabled:cursor-not-allowed"
              >
                {sendingCode ? 'Sending code…' : 'Send verification code →'}
              </button>
            </div>
          ) : (
            <div>
              <label className="block text-sm font-semibold text-gray-700 mb-1">
                Enter the 6-digit code sent to your email
              </label>
              <p className="text-xs text-gray-500 mb-2">
                Sent to: <code className="bg-gray-100 px-1 rounded">{leadData.email}</code>
              </p>
              <div className="flex gap-2">
                <input
                  type="text"
                  inputMode="numeric"
                  maxLength={6}
                  value={code}
                  onChange={(e) => setCode(e.target.value.replace(/\D/g, ''))}
                  placeholder="000000"
                  className="flex-1 rounded-xl border border-gray-300 bg-white px-4 py-2.5 text-center text-lg font-mono tracking-widest text-gray-900 focus:outline-none focus:ring-2 focus:ring-blue-500"
                />
                <button
                  onClick={handleVerify}
                  disabled={verifying || code.length < 6}
                  className="rounded-xl bg-blue-600 px-4 py-2.5 text-sm font-semibold text-white hover:bg-blue-700 disabled:opacity-50 disabled:cursor-not-allowed"
                >
                  {verifying ? 'Verifying…' : 'Verify'}
                </button>
              </div>
              <button
                onClick={handleSendCode}
                disabled={resendCooldown > 0 || sendingCode}
                className="mt-2 text-xs text-blue-600 hover:text-blue-700 disabled:text-gray-400"
              >
                {resendCooldown > 0 ? `Resend in ${resendCooldown}s` : 'Resend code'}
              </button>
            </div>
          )}
        </div>
      ) : (
        <div className="rounded-xl bg-green-50 border border-green-200 px-4 py-4 text-center">
          <div className="text-3xl mb-2">✅</div>
          <p className="text-sm font-semibold text-green-800">
            Email verified!
          </p>
        </div>
      )}

      {error && (
        <div className="rounded-xl bg-red-50 border border-red-200 px-4 py-3 text-sm text-red-700 mb-4 mt-4">
          {error}
        </div>
      )}

      {/* Start Session Button */}
      <button
        onClick={handleStartSession}
        disabled={!verified || startingSession}
        className="w-full rounded-xl bg-green-600 px-4 py-3 text-sm font-semibold text-white shadow-sm transition-colors hover:bg-green-700 focus:outline-none focus:ring-2 focus:ring-green-500 focus:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50 mt-6"
      >
        {startingSession
          ? 'Starting your sandbox…'
          : verified
            ? 'Start 15-minute sandbox →'
            : 'Verify your email to continue'}
      </button>

      {verified && (
        <p className="text-xs text-green-600 text-center mt-3">
          ✅ Identity verified! Click above to start exploring.
        </p>
      )}
    </div>
  );
}
