/**
 * LeadForm — Step 2 of the Explore ForgeCircle sandbox flow.
 *
 * Captures prospective client information:
 *   - Email (must be from an educational domain)
 *   - Phone (with country code, E.164 format)
 *   - First name, last name
 *   - Institution name
 *   - Role at the institution
 *   - Country
 *
 * Real-time eligibility check via check_sandbox_eligibility RPC.
 * Country-aware compliance messaging (DPDP, PDPA, PDPL).
 *
 * On submit, creates a sandbox_leads record and triggers dual OTP verification.
 */

import React, { useState, useMemo } from 'react';
import { supabase } from '../../utils/supabase';
import logger from '../../utils/logger';

const COUNTRY_CODES = [
  { code: '+91', country: 'India', flag: '🇮🇳' },
  { code: '+971', country: 'UAE', flag: '🇦🇪' },
  { code: '+65', country: 'Singapore', flag: '🇸🇬' },
  { code: '+60', country: 'Malaysia', flag: '🇲🇾' },
  { code: '+1', country: 'USA/Canada', flag: '🇺🇸' },
  { code: '+44', country: 'UK', flag: '🇬🇧' },
  { code: '+61', country: 'Australia', flag: '🇦🇺' },
];

const COUNTRIES = ['India', 'UAE', 'Singapore', 'Malaysia', 'Other'];

const ROLES = [
  'Principal',
  'Director',
  'Dean',
  'Alumni Officer',
  'Placement Officer',
  'IT Manager',
  'Registrar',
  'Other',
];

const COMPLIANCE_BY_COUNTRY = {
  India: { law: 'DPDP Act 2023', note: 'Compliant — verifiable consent, data fiduciary obligations met' },
  UAE: { law: 'PDPL', note: 'Aware — data residency roadmap in progress, DPA available' },
  Singapore: { law: 'PDPA', note: 'Compliant — school retains legal accountability, DPA available' },
  Malaysia: { law: 'PDPA 2010', note: 'Compliant + MOHE digitalization framework aligned' },
  Other: { law: 'GDPR-aware', note: 'DPA available on request' },
};

// Educational domain TLDs for client-side validation
const EDU_DOMAINS = [
  '.ac.in', '.edu.in', '.res.in',
  '.ac.ae', '.edu.ae',
  '.edu.sg', '.ac.sg',
  '.edu.my', '.ac.my',
  '.edu',
];

export default function LeadForm({ discipline, onBack }) {
  const [form, setForm] = useState({
    email: '',
    phone: '',
    phoneCountryCode: '+91',
    firstName: '',
    lastName: '',
    institutionName: '',
    role: 'Principal',
    country: 'India',
    // Honeypot field — hidden from real users, bots fill it automatically
    website: '',
  });
  const [eligibility, setEligibility] = useState(null);
  const [checking, setChecking] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState(null);

  // Extract domain from email for display
  const emailDomain = useMemo(() => {
    if (!form.email || !form.email.includes('@')) return '';
    return form.email.split('@')[1]?.toLowerCase() || '';
  }, [form.email]);

  // Check if email domain is educational
  const isEduDomain = useMemo(() => {
    if (!emailDomain) return null;
    return EDU_DOMAINS.some((tld) => emailDomain.endsWith(tld));
  }, [emailDomain]);

  // Normalize phone to E.164 format (digits only with country code)
  const phoneNormalized = useMemo(() => {
    const digits = form.phone.replace(/\D/g, '');
    const ccDigits = form.phoneCountryCode.replace(/\D/g, '');
    return ccDigits + digits;
  }, [form.phone, form.phoneCountryCode]);

  // Check eligibility when both email and phone are filled
  const checkEligibility = async () => {
    if (!form.email || !form.phone || !isEduDomain) return;
    setChecking(true);
    setError(null);
    try {
      const { data, error: rpcError } = await supabase.rpc('check_sandbox_eligibility', {
        p_email: form.email.trim().toLowerCase(),
        p_phone_normalized: phoneNormalized,
      });
      if (rpcError) throw rpcError;
      setEligibility(data);
    } catch (err) {
      logger.error('Eligibility check failed:', err);
      // Show warning but allow user to attempt submission
      setEligibility(null);
      setError('Could not verify eligibility. You can still submit, but your request may be rejected.');
    } finally {
      setChecking(false);
    }
  };

  const handleChange = (e) => {
    const { name, value } = e.target;
    setForm((prev) => ({ ...prev, [name]: value }));
    // Reset eligibility when email or phone changes
    if (name === 'email' || name === 'phone' || name === 'phoneCountryCode') {
      setEligibility(null);
    }
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setSubmitting(true);
    setError(null);

    try {
      // Validate
      if (!form.email || !form.email.includes('@')) {
        throw new Error('A valid institutional email is required');
      }
      if (!isEduDomain) {
        throw new Error(
          'Email must be from an educational domain (e.g., .ac.in, .edu.sg, .edu)'
        );
      }
      if (!form.phone || form.phone.length < 6) {
        throw new Error('A valid phone number is required');
      }
      if (!form.firstName || form.firstName.length < 1) {
        throw new Error('First name is required');
      }
      if (!form.institutionName || form.institutionName.length < 2) {
        throw new Error('Institution name is required');
      }

      // Check eligibility one more time
      const { data: eligData, error: eligError } = await supabase.rpc(
        'check_sandbox_eligibility',
        {
          p_email: form.email.trim().toLowerCase(),
          p_phone_normalized: phoneNormalized,
        }
      );
      if (eligError) throw eligError;
      if (eligData && !eligData.eligible) {
        const reasons = (eligData.reasons || [])
          .map((r) => r.message)
          .join('; ');
        throw new Error(reasons || 'You are not eligible for a sandbox session');
      }

      // Create the lead record
      const { data: leadId, error: leadError } = await supabase.rpc(
        'create_sandbox_lead',
        {
          p_email: form.email.trim().toLowerCase(),
          p_phone: form.phoneCountryCode + form.phone.replace(/\D/g, ''),
          p_phone_country_code: form.phoneCountryCode,
          p_phone_normalized: phoneNormalized,
          p_first_name: form.firstName.trim(),
          p_institution_name: form.institutionName.trim(),
          p_discipline: discipline,
          p_country: form.country,
          p_last_name: form.lastName.trim() || null,
          p_role: form.role,
          p_honeypot: form.website || null,
        }
      );
      if (leadError) throw leadError;
      if (!leadId) throw new Error('Failed to create lead record');

      logger.info('Sandbox lead created', { leadId, discipline });

      // OTP codes are NOT sent here — the DualVerification screen handles OTP
      // sending based on the user's chosen method (email, SMS, or WhatsApp).
      // This form only creates the lead record and advances to verification.

      const fullPhone = form.phoneCountryCode + form.phone.replace(/\D/g, '');

      // Navigate to verification step
      window.dispatchEvent(
        new CustomEvent('sandbox:lead-created', {
          detail: {
            leadId,
            email: form.email.trim().toLowerCase(),
            phone: fullPhone,
            discipline,
          },
        })
      );
    } catch (err) {
      logger.error('Lead form submission failed:', err);
      // Check for duplicate key constraint violations (unique email or phone)
      const isDuplicate = err.code === '23505' || (err.message && err.message.includes('duplicate key'));
      if (isDuplicate) {
        const isEmailDup = err.message && err.message.includes('email');
        const isPhoneDup = err.message && err.message.includes('phone');
        setError(
          isEmailDup
            ? 'This email has already been used to start a sandbox session. Please use a different institutional email, or check your inbox for the verification code.'
            : isPhoneDup
              ? 'This phone number has already been used to start a sandbox session. Please use a different phone number, or check your messages for the verification code.'
              : 'You have already started a sandbox session with these details. Please use different credentials or check your email for the verification code.'
        );
      } else {
        setError(err.message || 'Something went wrong. Please try again.');
      }
    } finally {
      setSubmitting(false);
    }
  };

  const compliance = COMPLIANCE_BY_COUNTRY[form.country] || COMPLIANCE_BY_COUNTRY.Other;

  return (
    <div className="rounded-2xl border border-gray-200 bg-white p-8 shadow-lg">
      {/* Back button */}
      <button
        onClick={onBack}
        className="text-sm text-gray-500 hover:text-gray-700 mb-4 flex items-center gap-1"
      >
        ← Back to discipline selection
      </button>

      <h2 className="text-2xl font-bold text-gray-900 mb-2">Your Details</h2>
      <p className="text-gray-600 mb-6">
        We need your institutional email to send you a verification code.
        Your phone is for our records — no SMS will be sent.
      </p>

      {/* Compliance Badge */}
      <div className="rounded-lg border border-green-200 bg-green-50 px-4 py-3 mb-6">
        <div className="flex items-center gap-2">
          <span className="text-lg">✅</span>
          <div>
            <p className="text-sm font-semibold text-green-800">
              {compliance.law}
            </p>
            <p className="text-xs text-green-700">{compliance.note}</p>
          </div>
        </div>
      </div>

      <form onSubmit={handleSubmit} className="space-y-5">
        {/* Email */}
        <div>
          <label className="block text-sm font-semibold text-gray-700 mb-1">
            Institutional Email <span className="text-red-500">*</span>
          </label>
          <input
            name="email"
            type="email"
            value={form.email}
            onChange={handleChange}
            onBlur={checkEligibility}
            placeholder="principal@iitb.ac.in"
            className="w-full rounded-xl border border-gray-300 bg-white px-4 py-2.5 text-sm text-gray-900 focus:outline-none focus:ring-2 focus:ring-blue-500"
            required
            autoComplete="email"
          />
          {emailDomain && (
            <div className="mt-1.5 text-xs">
              {isEduDomain ? (
                <span className="text-green-600 flex items-center gap-1">
                  ✅ Verified educational domain: {emailDomain}
                </span>
              ) : (
                <span className="text-red-500 flex items-center gap-1">
                  ⚠️ Not an educational domain. Use your institutional email
                  (e.g., .ac.in, .edu.sg, .edu)
                </span>
              )}
            </div>
          )}
        </div>

        {/* Phone */}
        <div>
          <label className="block text-sm font-semibold text-gray-700 mb-1">
            Phone Number <span className="text-red-500">*</span>
          </label>
          <div className="flex gap-2">
            <select
              name="phoneCountryCode"
              value={form.phoneCountryCode}
              onChange={handleChange}
              className="rounded-xl border border-gray-300 bg-white px-3 py-2.5 text-sm text-gray-900 focus:outline-none focus:ring-2 focus:ring-blue-500 flex-shrink-0"
            >
              {COUNTRY_CODES.map((cc) => (
                <option key={cc.code} value={cc.code}>
                  {cc.flag} {cc.code}
                </option>
              ))}
            </select>
            <input
              name="phone"
              type="tel"
              value={form.phone}
              onChange={handleChange}
              onBlur={checkEligibility}
              placeholder="98765 43210"
              className="flex-1 rounded-xl border border-gray-300 bg-white px-4 py-2.5 text-sm text-gray-900 focus:outline-none focus:ring-2 focus:ring-blue-500"
              required
              autoComplete="tel"
            />
          </div>
          {eligibility && !eligibility.eligible && (
            <div className="mt-2 rounded-lg bg-red-50 border border-red-200 px-3 py-2">
              {(eligibility.reasons || []).map((reason, i) => (
                <p key={i} className="text-xs text-red-600">
                  ⚠️ {reason.message}
                </p>
              ))}
            </div>
          )}
          {eligibility && eligibility.eligible && (
            <p className="mt-1.5 text-xs text-green-600">
              ✅ Phone number not previously used
            </p>
          )}
          {checking && (
            <p className="mt-1.5 text-xs text-gray-400">Checking eligibility…</p>
          )}
        </div>

        {/* Name */}
        <div className="grid grid-cols-2 gap-4">
          <div>
            <label className="block text-sm font-semibold text-gray-700 mb-1">
              First Name <span className="text-red-500">*</span>
            </label>
            <input
              name="firstName"
              type="text"
              value={form.firstName}
              onChange={handleChange}
              placeholder="Ashwin"
              className="w-full rounded-xl border border-gray-300 bg-white px-4 py-2.5 text-sm text-gray-900 focus:outline-none focus:ring-2 focus:ring-blue-500"
              required
              autoComplete="given-name"
            />
          </div>
          <div>
            <label className="block text-sm font-semibold text-gray-700 mb-1">
              Last Name
            </label>
            <input
              name="lastName"
              type="text"
              value={form.lastName}
              onChange={handleChange}
              placeholder="Kumar"
              className="w-full rounded-xl border border-gray-300 bg-white px-4 py-2.5 text-sm text-gray-900 focus:outline-none focus:ring-2 focus:ring-blue-500"
              autoComplete="family-name"
            />
          </div>
        </div>

        {/* Institution Name */}
        <div>
          <label className="block text-sm font-semibold text-gray-700 mb-1">
            Institution Name <span className="text-red-500">*</span>
          </label>
          <input
            name="institutionName"
            type="text"
            value={form.institutionName}
            onChange={handleChange}
            placeholder="IIT Bombay"
            className="w-full rounded-xl border border-gray-300 bg-white px-4 py-2.5 text-sm text-gray-900 focus:outline-none focus:ring-2 focus:ring-blue-500"
            required
          />
        </div>

        {/* Role + Country */}
        <div className="grid grid-cols-2 gap-4">
          <div>
            <label className="block text-sm font-semibold text-gray-700 mb-1">
              Your Role <span className="text-red-500">*</span>
            </label>
            <select
              name="role"
              value={form.role}
              onChange={handleChange}
              className="w-full rounded-xl border border-gray-300 bg-white px-4 py-2.5 text-sm text-gray-900 focus:outline-none focus:ring-2 focus:ring-blue-500"
            >
              {ROLES.map((r) => (
                <option key={r} value={r}>
                  {r}
                </option>
              ))}
            </select>
          </div>
          <div>
            <label className="block text-sm font-semibold text-gray-700 mb-1">
              Country <span className="text-red-500">*</span>
            </label>
            <select
              name="country"
              value={form.country}
              onChange={handleChange}
              className="w-full rounded-xl border border-gray-300 bg-white px-4 py-2.5 text-sm text-gray-900 focus:outline-none focus:ring-2 focus:ring-blue-500"
            >
              {COUNTRIES.map((c) => (
                <option key={c} value={c}>
                  {c}
                </option>
              ))}
            </select>
          </div>
        </div>

        {/* Honeypot field — hidden from real users, bots fill it automatically */}
        <div
          aria-hidden="true"
          style={{
            position: 'absolute',
            left: '-9999px',
            width: '1px',
            height: '1px',
            overflow: 'hidden',
          }}
        >
          <label htmlFor="website">Website (leave blank)</label>
          <input
            id="website"
            name="website"
            type="text"
            value={form.website}
            onChange={handleChange}
            tabIndex={-1}
            autoComplete="off"
          />
        </div>

        {/* Error */}
        {error && (
          <div className="rounded-xl bg-red-50 border border-red-200 px-4 py-3 text-sm text-red-700">
            {error}
          </div>
        )}

        {/* Submit */}
        <button
          type="submit"
          disabled={submitting || (isEduDomain === false)}
          className="w-full rounded-xl bg-blue-600 px-4 py-3 text-sm font-semibold text-white shadow-sm transition-colors hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-blue-500 focus:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50"
        >
          {submitting
            ? 'Creating your lead…'
            : 'Continue to verification →'}
        </button>

        <p className="text-xs text-gray-400 text-center">
          By starting a sandbox session, you agree to receive verification codes
          via email and SMS. Your data is deleted after 15 minutes.
        </p>
      </form>
    </div>
  );
}
