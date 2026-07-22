import React, { useState, useEffect } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import {
  EnvelopeIcon,
  ShieldCheckIcon,
  ExclamationCircleIcon,
  ArrowPathIcon,
} from '@heroicons/react/24/outline';
import { supabase } from '../../utils/supabase';
import { validateInvitationToken } from '../../api/admin';
import { validatePassword } from '../../utils/passwordPolicy';
import { sendWelcomeEmail } from '../../utils/emailService';
import toast from 'react-hot-toast';
import logger from '../../utils/logger';

const AcceptInvitePage = () => {
  const [searchParams] = useSearchParams();
  const navigate = useNavigate();
  const token = searchParams.get('token');

  const [invitation, setInvitation] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [submitting, setSubmitting] = useState(false);

  const [formData, setFormData] = useState({
    password: '',
    confirmPassword: '',
    phone: '',
  });

  useEffect(() => {
    if (!token) {
      setError('No invitation token provided. Please use the link from your invitation email.');
      setLoading(false);
      return;
    }

    const validate = async () => {
      try {
        const result = await validateInvitationToken(token);
        if (result && result.valid) {
          setInvitation(result);
          setFormData((prev) => ({
            ...prev,
            phone: '',
          }));
        } else {
          setError(result?.reason || 'Invalid invitation token.');
        }
      } catch (err) {
        logger.error('Token validation failed:', err);
        setError('Failed to validate invitation. The link may be invalid or expired.');
      } finally {
        setLoading(false);
      }
    };

    validate();
  }, [token]);

  const handleInputChange = (e) => {
    const { name, value } = e.target;
    setFormData((prev) => ({ ...prev, [name]: value }));
  };

  const handleAccept = async (e) => {
    e.preventDefault();

    const pwCheck = validatePassword(formData.password, invitation?.email);
    if (!pwCheck.ok) {
      toast.error(pwCheck.message);
      return;
    }
    if (formData.password !== formData.confirmPassword) {
      toast.error('Passwords do not match.');
      return;
    }

    setSubmitting(true);
    try {
      // Sign up with the invitation token in metadata
      // The handle_new_user trigger will read the token and assign the correct role
      const { data, error: signUpError } = await supabase.auth.signUp({
        email: invitation.email,
        password: formData.password,
        options: {
          data: {
            first_name: invitation.first_name || '',
            last_name: invitation.last_name || '',
            phone: formData.phone || '',
            invitation_token: token,
            user_type: invitation.role,
            role: invitation.role,
          },
          emailRedirectTo: `${window.location.origin}/auth/callback`,
        },
      });

      if (signUpError) {
        throw signUpError;
      }

      // Try to send welcome email (non-blocking)
      try {
        await sendWelcomeEmail({
          email: invitation.email,
          first_name: invitation.first_name || 'there',
        });
      } catch (emailErr) {
        logger.error('Welcome email failed:', emailErr);
      }

      toast.success('Account created! You are now registered as ' + invitation.role.replace(/_/g, ' '));

      // If session is returned (email confirmation off), redirect to dashboard
      if (data?.user?.id) {
        // Force a full page reload to let AuthContext reinitialize with the new session
        window.location.href = '/dashboard';
      } else {
        // Email confirmation required
        navigate('/login', {
          state: {
            message: 'Please check your email to confirm your account, then log in.',
          },
        });
      }
    } catch (err) {
      logger.error('Accept invite signup failed:', err);
      toast.error(err.message || 'Failed to create account. You may already be registered with this email.');
    } finally {
      setSubmitting(false);
    }
  };

  // Loading state
  if (loading) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-gray-50">
        <div className="text-center">
          <ArrowPathIcon className="h-8 w-8 animate-spin text-ocean-600 mx-auto mb-3" />
          <p className="text-gray-600">Validating your invitation...</p>
        </div>
      </div>
    );
  }

  // Error state
  if (error) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-gray-50 px-4">
        <div className="max-w-md w-full">
          <div className="bg-white rounded-xl shadow-lg p-8 text-center">
            <ExclamationCircleIcon className="h-12 w-12 text-red-500 mx-auto mb-4" />
            <h1 className="text-xl font-bold text-gray-900 mb-2">Invitation Invalid</h1>
            <p className="text-gray-600 mb-6">{error}</p>
            <button
              onClick={() => navigate('/login')}
              className="rounded-lg bg-ocean-600 px-5 py-2 text-sm font-medium text-white hover:bg-ocean-700"
            >
              Go to Login
            </button>
          </div>
        </div>
      </div>
    );
  }

  // Valid invitation — show registration form
  const roleName = invitation.role?.replace(/_/g, ' ') || 'User';

  return (
    <div className="min-h-screen flex items-center justify-center bg-gray-50 px-4 py-8">
      <div className="max-w-md w-full">
        <div className="bg-white rounded-xl shadow-lg p-8">
          {/* Header */}
          <div className="text-center mb-6">
            <div className="inline-flex items-center justify-center w-14 h-14 rounded-full bg-ocean-100 mb-3">
              <EnvelopeIcon className="h-7 w-7 text-ocean-600" />
            </div>
            <h1 className="text-2xl font-bold text-gray-900">Accept Your Invitation</h1>
            <p className="text-sm text-gray-500 mt-1">
              You've been invited to join as <span className="font-semibold capitalize text-ocean-700">{roleName}</span>
            </p>
          </div>

          {/* Invitation Details */}
          <div className="rounded-lg bg-ocean-50 border border-ocean-200 p-4 mb-6">
            <div className="flex items-center gap-2 text-sm text-ocean-800">
              <ShieldCheckIcon className="h-5 w-5 flex-shrink-0" />
              <div>
                <p className="font-medium">{invitation.email}</p>
                <p className="text-xs text-ocean-600 capitalize">Role: {roleName}</p>
                {invitation.first_name && (
                  <p className="text-xs text-ocean-600">Name: {invitation.first_name} {invitation.last_name || ''}</p>
                )}
              </div>
            </div>
          </div>

          {/* Registration Form */}
          <form onSubmit={handleAccept} className="space-y-4">
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Password <span className="text-red-500">*</span>
              </label>
              <input
                type="password"
                name="password"
                value={formData.password}
                onChange={handleInputChange}
                required
                minLength={8}
                placeholder="At least 8 characters"
                className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Confirm Password <span className="text-red-500">*</span>
              </label>
              <input
                type="password"
                name="confirmPassword"
                value={formData.confirmPassword}
                onChange={handleInputChange}
                required
                minLength={8}
                placeholder="Re-enter password"
                className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Phone (optional)
              </label>
              <input
                type="tel"
                name="phone"
                value={formData.phone}
                onChange={handleInputChange}
                placeholder="+91 9876543210"
                className="w-full rounded-lg border border-gray-300 px-3 py-2 text-sm focus:border-ocean-500 focus:ring-1 focus:ring-ocean-500"
              />
            </div>

            <button
              type="submit"
              disabled={submitting}
              className="w-full inline-flex items-center justify-center gap-2 rounded-lg bg-ocean-600 px-5 py-2.5 text-sm font-medium text-white hover:bg-ocean-700 disabled:opacity-50 disabled:cursor-not-allowed"
            >
              {submitting ? (
                <>
                  <ArrowPathIcon className="h-4 w-4 animate-spin" />
                  Creating account...
                </>
              ) : (
                <>
                  <ShieldCheckIcon className="h-4 w-4" />
                  Accept & Create Account
                </>
              )}
            </button>
          </form>

          <p className="text-xs text-gray-400 text-center mt-4">
            By accepting this invitation, you agree to the platform's terms of service and privacy policy.
          </p>
        </div>
      </div>
    </div>
  );
};

export default AcceptInvitePage;
