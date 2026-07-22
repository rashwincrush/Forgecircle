import logger from '../../utils/logger';
import React, { useEffect, useState } from 'react';
import { useNavigate, useLocation, Link } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import { SUPPORT_EMAIL, SUPPORT_MAILTO } from '../../constants/support';
import LoadingSpinner from '../common/LoadingSpinner';
import toast from 'react-hot-toast';
import AuthLayout from './AuthLayout';
import './authV2.css';

const VerifyEmailPage = () => {
  const navigate = useNavigate();
  const location = useLocation();
  const [email, setEmail] = useState(location.state?.email || '');
  const [loading, setLoading] = useState(false);
  const [resendLoading, setResendLoading] = useState(false);
  const [resent, setResent] = useState(false);
  const [countdown, setCountdown] = useState(60);

  useEffect(() => {
    const params = new URLSearchParams(location.search);
    const emailFromQuery = params.get('email');
    // Validate email format before using URL parameter (prevent XSS via crafted URLs)
    if (emailFromQuery && !email && /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(emailFromQuery)) {
      setEmail(emailFromQuery);
    }
  }, [location.search, email]);

  useEffect(() => {
    if (countdown > 0 && resent) {
      const timer = setTimeout(() => setCountdown(c => c - 1), 1000);
      return () => clearTimeout(timer);
    }
  }, [countdown, resent]);

  const handleResendEmail = async () => {
    if (!email || resendLoading) return;
    setResendLoading(true);
    try {
      const { error } = await supabase.auth.resend({ type: 'signup', email });
      if (error) throw error;
      setResent(true);
      setCountdown(60);
      toast.success('Verification email resent!');
    } catch (err) {
      logger.error('Error resending verification email:', err);
      toast.error('Failed to resend email: ' + (err.message || 'Please try again'));
    } finally {
      setResendLoading(false);
    }
  };

  const handleCheckVerification = async () => {
    setLoading(true);
    try {
      const { data: { session }, error } = await supabase.auth.getSession();
      if (error) throw error;
      if (session?.user?.email_confirmed_at) {
        navigate('/approval-pending', { replace: true });
      } else {
        toast('Email not yet verified. Please check your inbox and click the link.');
      }
    } catch (err) {
      logger.error('Error checking verification status:', err);
      toast.error('Unable to check status. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  const nextSteps = [
    'Click the verification link in your email',
    'Log in with your credentials',
    'Wait for admin/institution approval',
    'Complete role-specific onboarding',
  ];

  return (
    <AuthLayout
      tagline="We sent a confirmation link to your email address."
      currentStep={2}
    >
      <div className="auth-v2-status-icon verified">{'\u2709'}</div>
      <h1>Verify your email</h1>
      <p className="auth-v2-subtitle">Open the confirmation message and click the link to verify your email address.</p>

      <div className="auth-v2-alert auth-v2-alert-info">
        <span className="auth-v2-alert-icon">{'\u2139'}</span>
        <div>
          <strong>Sent to:</strong> {email || '(email not provided)'}<br />
          <span style={{ fontSize: '11px', color: '#94A3B8' }}>This verification is required before you can log in.</span>
        </div>
      </div>

      <div className="auth-v2-label" style={{ marginBottom: '12px' }}>What happens next</div>
      <div style={{ display: 'flex', flexDirection: 'column', gap: '8px', marginBottom: '24px' }}>
        {nextSteps.map((step, idx) => (
          <div key={idx} style={{ display: 'flex', alignItems: 'center', gap: '12px', padding: '12px 16px', border: '1px solid #E2E8F0', borderRadius: '12px' }}>
            <div style={{ width: '24px', height: '24px', background: '#CCFBF1', color: '#0D9488', borderRadius: '50%', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: '12px', fontWeight: 700, flexShrink: 0 }}>
              {idx + 1}
            </div>
            <span style={{ fontSize: '13px', fontWeight: 600, color: '#0F172A' }}>{step}</span>
          </div>
        ))}
      </div>

      <div style={{ display: 'flex', gap: '16px' }}>
        <button onClick={handleResendEmail} disabled={resendLoading || (resent && countdown > 0) || !email} className="auth-v2-btn-primary" style={{ flex: 1, marginBottom: 0 }}>
          {resent && countdown > 0 ? `Resend in ${countdown}s` : resendLoading ? 'Sending...' : 'Resend email'}
        </button>
        <button onClick={handleCheckVerification} disabled={loading} className="auth-v2-btn-secondary" style={{ flex: 1 }}>
          {loading ? <><LoadingSpinner size="sm" /> Checking...</> : "I've verified — Log in"}
        </button>
      </div>

      <div className="auth-v2-footer">
        <Link to="/register">Back to sign up</Link>
      </div>

      <p style={{ fontSize: '12px', color: '#94A3B8', textAlign: 'center', marginTop: '16px' }}>
        Need help? Contact <a href={SUPPORT_MAILTO} style={{ color: '#0D9488', fontWeight: 700 }}>{SUPPORT_EMAIL}</a>
      </p>
    </AuthLayout>
  );
};

export default VerifyEmailPage;
