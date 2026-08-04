/**
 * DualVerification — Step 3 of the Explore ForgeCircle sandbox flow.
 *
 * Collects both email AND phone (both required for uniqueness/dedup),
 * but the user only needs to complete ONE verification method:
 *   - Email OTP (via Supabase Auth)
 *   - SMS OTP (via Supabase Auth)
 *   - WhatsApp OTP (via custom edge function + sandbox_otp_codes table)
 *
 * Once any one method is verified, start_sandbox_session is called.
 */

import React, { useState, useEffect } from 'react';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';

const METHODS = [
  { key: 'email', label: 'Email', icon: '📧', description: 'Get a code via email' },
  { key: 'sms', label: 'SMS', icon: '📱', description: 'Get a code via text message' },
  { key: 'whatsapp', label: 'WhatsApp', icon: '💬', description: 'Get a code via WhatsApp' },
];

export default function DualVerification({ leadData, onVerified, onBack }) {
  const [selectedMethod, setSelectedMethod] = useState('email');
  const [code, setCode] = useState('');
  const [codeSent, setCodeSent] = useState(false);
  const [verified, setVerified] = useState(false);
  const [verifying, setVerifying] = useState(false);
  const [sendingCode, setSendingCode] = useState(false);
  const [startingSession, setStartingSession] = useState(false);
  const [error, setError] = useState(null);
  const [resendCooldown, setResendCooldown] = useState(0);
  const [whatsappStub, setWhatsappStub] = useState(false);

  // Resend cooldown timer
  useEffect(() => {
    if (resendCooldown <= 0) return;
    const timer = setTimeout(() => setResendCooldown((c) => c - 1), 1000);
    return () => clearTimeout(timer);
  }, [resendCooldown]);

  // Reset state when method changes
  const handleMethodChange = (method) => {
    if (verifying || sendingCode || startingSession) return;
    setSelectedMethod(method);
    setCode('');
    setCodeSent(false);
    setVerified(false);
    setError(null);
    setWhatsappStub(false);
  };

  // Send OTP code via the selected method
  const handleSendCode = async () => {
    setSendingCode(true);
    setError(null);
    try {
      if (selectedMethod === 'email') {
        const { error: otpError } = await supabase.auth.signInWithOtp({
          email: leadData.email,
          options: {
            shouldCreateUser: true,
            data: { sandbox_lead_id: leadData.leadId, sandbox_flow: true },
          },
        });
        if (otpError) {
          logger.warn('Email OTP send failed (continuing anyway):', otpError);
        }
      } else if (selectedMethod === 'sms') {
        const { error: otpError } = await supabase.auth.signInWithOtp({
          phone: leadData.phone,
          options: {
            shouldCreateUser: true,
            data: { sandbox_lead_id: leadData.leadId, sandbox_flow: true },
          },
        });
        if (otpError) {
          logger.warn('SMS OTP send failed (continuing anyway):', otpError);
        }
      } else if (selectedMethod === 'whatsapp') {
        // Call the edge function to send WhatsApp OTP
        const { data: funcData, error: funcError } = await supabase.functions.invoke(
          'sandbox-whatsapp-otp',
          {
            body: {
              p_lead_id: leadData.leadId,
              p_phone_normalized: leadData.phone.replace(/\D/g, ''),
            },
          }
        );
        if (funcError) {
          logger.warn('WhatsApp OTP send failed (continuing anyway):', funcError);
        }
        if (funcData?.stub) {
          setWhatsappStub(true);
        }
      }
      setCodeSent(true);
      setResendCooldown(30);
      logger.info(`OTP sent via ${selectedMethod} for sandbox lead`, { leadId: leadData.leadId });
    } catch (err) {
      logger.error(`Send ${selectedMethod} OTP failed:`, err);
      setError(err.message || `Failed to send ${selectedMethod} code.`);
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
      if (selectedMethod === 'email') {
        const { error: verifyError } = await supabase.auth.verifyOtp({
          email: leadData.email,
          token: code,
          type: 'email',
        });
        if (verifyError) throw verifyError;
      } else if (selectedMethod === 'sms') {
        const { error: verifyError } = await supabase.auth.verifyOtp({
          phone: leadData.phone,
          token: code,
          type: 'sms',
        });
        if (verifyError) throw verifyError;
      } else if (selectedMethod === 'whatsapp') {
        // Verify via the edge function
        const { data: verifyData, error: verifyError } = await supabase.functions.invoke(
          'sandbox-whatsapp-otp',
          {
            body: {
              action: 'verify',
              p_lead_id: leadData.leadId,
              p_code: code,
            },
          }
        );
        if (verifyError) throw verifyError;
        if (!verifyData?.verified) {
          throw new Error(verifyData?.error || 'Invalid or expired WhatsApp code');
        }
      }
      setVerified(true);
      logger.info(`${selectedMethod} verified for sandbox lead`, { leadId: leadData.leadId });
    } catch (err) {
      logger.error(`${selectedMethod} verification failed:`, err);
      setError(err.message || `Invalid code. Please try again.`);
    } finally {
      setVerifying(false);
    }
  };

  // Start the sandbox session after any one verification
  const handleStartSession = async () => {
    setStartingSession(true);
    setError(null);
    try {
      // Mark lead as verified in the database
      const { error: updateError } = await supabase.rpc('update_sandbox_lead_verification', {
        p_lead_id: leadData.leadId,
        p_email_verified: selectedMethod === 'email',
        p_phone_verified: selectedMethod === 'sms',
        p_whatsapp_verified: selectedMethod === 'whatsapp',
      });
      if (updateError) {
        logger.warn('Failed to update lead verification status:', updateError);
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

  const methodLabel = METHODS.find((m) => m.key === selectedMethod)?.label || '';
  const destination =
    selectedMethod === 'email' ? leadData.email : selectedMethod === 'sms' ? leadData.phone : leadData.phone;

  return (
    <div className="rounded-2xl border border-gray-200 bg-white p-8 shadow-lg">
      <button
        onClick={onBack}
        className="text-sm text-gray-500 hover:text-gray-700 mb-4 flex items-center gap-1"
      >
        ← Back to form
      </button>

      <h2 className="text-2xl font-bold text-gray-900 mb-2">Verify Your Identity</h2>
      <p className="text-gray-600 mb-6">
        Choose one method below to receive a 6-digit verification code.
        We collect both your email and phone for uniqueness — but you only need to verify via one.
      </p>

      {/* Method Selection */}
      <div className="grid grid-cols-3 gap-3 mb-6">
        {METHODS.map((method) => (
          <button
            key={method.key}
            onClick={() => handleMethodChange(method.key)}
            disabled={verifying || sendingCode || startingSession || verified}
            className={`rounded-xl border-2 p-4 text-center transition-all ${
              selectedMethod === method.key
                ? 'border-blue-500 bg-blue-50'
                : 'border-gray-200 bg-white hover:border-gray-300'
            } disabled:opacity-50 disabled:cursor-not-allowed`}
          >
            <div className="text-2xl mb-1">{method.icon}</div>
            <div className="text-sm font-semibold text-gray-900">{method.label}</div>
            <div className="text-xs text-gray-500 mt-0.5">{method.description}</div>
          </button>
        ))}
      </div>

      {/* WhatsApp stub notice */}
      {whatsappStub && (
        <div className="rounded-lg border border-slate-200 bg-slate-50 px-4 py-3 mb-4">
          <p className="text-xs text-slate-800">
            ⚠️ WhatsApp OTP is running in test mode. In production, the code will be sent via WhatsApp Business API.
            Check the server logs for the code in development.
          </p>
        </div>
      )}

      {/* Code Input Section */}
      {!verified ? (
        <div className="space-y-4">
          {/* Send code button (if not yet sent) */}
          {!codeSent ? (
            <div>
              <p className="text-sm text-gray-600 mb-3">
                We'll send a 6-digit code to{' '}
                <code className="bg-gray-100 px-1.5 py-0.5 rounded text-sm">{destination}</code>{' '}
                via {methodLabel}.
              </p>
              <button
                onClick={handleSendCode}
                disabled={sendingCode}
                className="w-full rounded-xl bg-blue-600 px-4 py-3 text-sm font-semibold text-white hover:bg-blue-700 disabled:opacity-50 disabled:cursor-not-allowed"
              >
                {sendingCode ? 'Sending code…' : `Send code via ${methodLabel} →`}
              </button>
            </div>
          ) : (
            <div>
              <label className="block text-sm font-semibold text-gray-700 mb-1">
                Enter the 6-digit code sent to your {methodLabel.toLowerCase()}
              </label>
              <p className="text-xs text-gray-500 mb-2">
                Sent to: <code className="bg-gray-100 px-1 rounded">{destination}</code>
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
                {resendCooldown > 0
                  ? `Resend in ${resendCooldown}s`
                  : `Resend ${methodLabel.toLowerCase()} code`}
              </button>
            </div>
          )}
        </div>
      ) : (
        <div className="rounded-xl bg-green-50 border border-green-200 px-4 py-4 text-center">
          <div className="text-3xl mb-2">✅</div>
          <p className="text-sm font-semibold text-green-800">
            Verified via {methodLabel}!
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
            : 'Verify your identity to continue'}
      </button>

      {verified && (
        <p className="text-xs text-green-600 text-center mt-3">
          ✅ Identity verified! Click above to start exploring.
        </p>
      )}
    </div>
  );
}
