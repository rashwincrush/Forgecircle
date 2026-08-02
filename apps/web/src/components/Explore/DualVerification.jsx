/**
 * DualVerification — Email and Phone OTP verification for the sandbox.
 *
 * Props:
 *   - leadData: { email, phone, leadId, ... }
 *   - onVerified: callback invoked when verification completes
 *   - onBack:    callback for the back button
 *
 * Features:
 *   - Email OTP: 6-digit code input (always shown)
 *   - Phone OTP: 6-digit code input (only if phone was provided)
 *   - On verify: calls verify_sandbox_otp RPC (if it exists, else skips verification)
 *   - If OTP RPCs don't exist yet, this component is a no-op that just calls onVerified()
 *
 * Test IDs: otp-email-input, otp-phone-input, otp-verify-button
 */

import React, { useState, useRef } from 'react';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';

export default function DualVerification({ leadData, onVerified, onBack }) {
  const hasPhone = Boolean(leadData?.phone);
  const [emailOtp, setEmailOtp] = useState(['', '', '', '', '', '']);
  const [phoneOtp, setPhoneOtp] = useState(['', '', '', '', '', '']);
  const [verifying, setVerifying] = useState(false);
  const [error, setError] = useState(null);

  const emailRefs = useRef([]);
  const phoneRefs = useRef([]);

  const handleOtpChange = (index, value, otpArray, setOtpArray, refs) => {
    const digit = value.replace(/\D/g, '').slice(-1);
    const newOtp = [...otpArray];
    newOtp[index] = digit;
    setOtpArray(newOtp);

    if (digit && index < 5 && refs.current[index + 1]) {
      refs.current[index + 1].focus();
    }
  };

  const handleOtpKeyDown = (e, index, otpArray, setOtpArray, refs) => {
    if (e.key === 'Backspace' && !otpArray[index] && index > 0 && refs.current[index - 1]) {
      refs.current[index - 1].focus();
    }
  };

  const handleOtpPaste = (e, setOtpArray, refs) => {
    e.preventDefault();
    const pasted = e.clipboardData.getData('text').replace(/\D/g, '').slice(0, 6);
    if (!pasted) return;
    const newOtp = ['', '', '', '', '', ''];
    for (let i = 0; i < pasted.length && i < 6; i++) {
      newOtp[i] = pasted[i];
    }
    setOtpArray(newOtp);
    const lastFilled = Math.min(pasted.length - 1, 5);
    if (refs.current[lastFilled]) {
      refs.current[lastFilled].focus();
    }
  };

  const emailOtpString = emailOtp.join('');
  const phoneOtpString = phoneOtp.join('');
  const emailComplete = emailOtpString.length === 6;
  const phoneComplete = !hasPhone || phoneOtpString.length === 6;
  const canVerify = emailComplete && phoneComplete && !verifying;

  const handleVerify = async () => {
    if (!canVerify) return;
    setVerifying(true);
    setError(null);

    try {
      let verified = false;

      try {
        const { data, error: rpcError } = await supabase.rpc('verify_sandbox_otp', {
          p_lead_id: leadData?.leadId,
          p_email_code: emailOtpString,
          p_phone_code: hasPhone ? phoneOtpString : null,
        });

        if (rpcError) {
          logger.warn('verify_sandbox_otp RPC failed (may not exist), skipping verification:', rpcError);
          verified = true;
        } else if (data) {
          verified = data.verified !== false;
        } else {
          verified = true;
        }
      } catch (err) {
        logger.warn('verify_sandbox_otp error (RPC may not exist), skipping verification:', err);
        verified = true;
      }

      if (verified) {
        logger.info('Sandbox OTP verification completed', { leadId: leadData?.leadId });
        onVerified?.(leadData);
      } else {
        setError('Verification failed. Please check your codes and try again.');
      }
    } catch (err) {
      logger.error('Dual verification failed:', err);
      setError(err.message || 'Verification failed. Please try again.');
    } finally {
      setVerifying(false);
    }
  };

  const renderOtpInputs = (otpArray, setOtpArray, refs, testIdPrefix) => (
    <div className="flex gap-2" onPaste={(e) => handleOtpPaste(e, setOtpArray, refs)}>
      {otpArray.map((digit, index) => (
        <input
          key={index}
          ref={(el) => (refs.current[index] = el)}
          type="text"
          inputMode="numeric"
          maxLength={1}
          value={digit}
          onChange={(e) => handleOtpChange(index, e.target.value, otpArray, setOtpArray, refs)}
          onKeyDown={(e) => handleOtpKeyDown(e, index, otpArray, setOtpArray, refs)}
          className="w-12 h-14 text-center text-xl font-bold rounded-lg border border-gray-300 focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
          aria-label={`${testIdPrefix} digit ${index + 1}`}
        />
      ))}
    </div>
  );

  return (
    <div className="rounded-2xl border border-gray-200 bg-white p-8 shadow-lg">
      {onBack && (
        <button
          onClick={onBack}
          className="text-sm text-gray-500 hover:text-gray-700 mb-4 flex items-center gap-1"
        >
          ← Back
        </button>
      )}

      <h2 className="text-2xl font-bold text-gray-900 mb-2">Verify Your Identity</h2>
      <p className="text-gray-600 mb-6">
        Enter the 6-digit verification codes sent to your email
        {hasPhone && ' and phone'}.
      </p>

      {/* Email OTP */}
      <div className="mb-6">
        <label className="block text-sm font-medium text-gray-700 mb-2">
          Email Verification Code
        </label>
        <div data-testid="otp-email-input">
          {renderOtpInputs(emailOtp, setEmailOtp, emailRefs, 'email')}
        </div>
      </div>

      {/* Phone OTP (only if phone was provided) */}
      {hasPhone && (
        <div className="mb-6">
          <label className="block text-sm font-medium text-gray-700 mb-2">
            Phone Verification Code
          </label>
          <div data-testid="otp-phone-input">
            {renderOtpInputs(phoneOtp, setPhoneOtp, phoneRefs, 'phone')}
          </div>
        </div>
      )}

      {/* Error Message */}
      {error && (
        <div className="rounded-lg border border-red-200 bg-red-50 px-4 py-3 mb-4">
          <p className="text-sm text-red-700">{error}</p>
        </div>
      )}

      {/* Verify Button */}
      <button
        data-testid="otp-verify-button"
        onClick={handleVerify}
        disabled={!canVerify}
        className="w-full rounded-xl bg-blue-600 px-4 py-3 text-sm font-semibold text-white hover:bg-blue-700 disabled:opacity-50 disabled:cursor-not-allowed transition-colors flex items-center justify-center gap-2"
      >
        {verifying ? (
          <>
            <svg className="animate-spin h-4 w-4" fill="none" viewBox="0 0 24 24">
              <circle className="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4" />
              <path className="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4z" />
            </svg>
            Verifying...
          </>
        ) : (
          'Verify & Continue →'
        )}
      </button>

      <p className="text-xs text-gray-400 mt-4 text-center">
        Didn't receive a code? Verification may be skipped in demo mode.
      </p>
    </div>
  );
}
