import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { getCurrentUser, getMyProfileFull, signOutAuth } from '../../api/auth';
import { ArrowPathIcon, EnvelopeIcon, ArrowRightOnRectangleIcon } from '@heroicons/react/24/outline';
import toast from 'react-hot-toast';
import AuthLayout from './AuthLayout';
import { SUPPORT_EMAIL, SUPPORT_MAILTO } from '../../constants/support';
import './authV2.css';

export default function ApprovalPendingScreen() {
  const navigate = useNavigate();
  const [checking, setChecking] = useState(false);
  const [pollError, setPollError] = useState(null);
  const [failedPolls, setFailedPolls] = useState(0);
  const [countdown, setCountdown] = useState(30);

  useEffect(() => {
    const interval = setInterval(() => {
      checkApproval();
    }, 30000);
    return () => clearInterval(interval);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // P2-6: Visible countdown timer for auto-refresh
  useEffect(() => {
    const timer = setInterval(() => {
      setCountdown((prev) => (prev <= 1 ? 30 : prev - 1));
    }, 1000);
    return () => clearInterval(timer);
  }, []);

  // Reset countdown when a manual check runs
  const handleManualCheck = () => {
    setCountdown(30);
    checkApproval();
  };

  const checkApproval = async () => {
    setChecking(true);
    try {
      const user = await getCurrentUser();
      if (!user) {
        navigate('/login');
        return;
      }

      // Use the SECURITY DEFINER RPC (same as AuthContext) because direct
      // select on profiles fails with CLS "permission denied for table profiles"
      const profile = await getMyProfileFull();

      // Rejected → redirect to rejection page
      if (profile?.approval_status === 'rejected') {
        // Full reload to force AuthContext to re-fetch with updated status
        window.location.href = '/rejection';
        return;
      }

      if (profile?.approval_status === 'approved' && profile?.is_approved) {
        toast.success('Your account has been approved!');
        // Full reload to force AuthContext to re-fetch with updated status.
        // navigate() alone doesn't work because ProtectedRoute checks the
        // stale AuthContext profile and bounces back to /approval-pending.
        const hasBasic = profile?.first_name && profile?.last_name;
        const employerComplete = hasBasic && profile?.company_name;
        const studentComplete = hasBasic && profile?.expected_graduation_year;
        const alumniComplete = hasBasic && profile?.graduation_year && profile?.degree_program;
        const role = profile?.primary_role || profile?.account_type;
        const roleAwareComplete =
          role === 'employer' ? employerComplete :
          role === 'student' ? studentComplete :
          role === 'placement_officer' ? hasBasic :
          alumniComplete;

        if (!profile?.is_profile_complete && !roleAwareComplete) {
          window.location.href = '/onboarding';
        } else {
          window.location.href = '/dashboard';
        }
      }
      // P0 fix: clear error on successful poll
      setPollError(null);
      setFailedPolls(0);
    } catch (err) {
      // P0 fix: no more silent fail — show error to user + stop after 10 failures
      setFailedPolls(prev => prev + 1);
      if (failedPolls >= 10) {
        setPollError('Unable to check approval status after multiple attempts. Please refresh the page or contact support.');
      } else {
        const isNetwork = err?.message?.includes('network') || err?.message?.includes('fetch');
        setPollError(isNetwork
          ? 'Network error — will retry automatically.'
          : 'Could not check approval status — will retry automatically.');
      }
    } finally {
      setChecking(false);
    }
  };

  const handleLogout = async () => {
    await signOutAuth();
    navigate('/login');
  };

  return (
    <AuthLayout
      tagline="Your account is pending approval from the institution admin."
      currentStep={4}
    >
      <div className="auth-v2-status-icon pending" aria-hidden="true">{'\u231B'}</div>
      <h1>Awaiting approval</h1>
      <p className="auth-v2-subtitle">
        Thank you for registering! Your account is currently under review by our admin team.
      </p>

      {pollError && (
        <div className="auth-v2-alert auth-v2-alert-error" role="alert" aria-live="assertive">
          <span className="auth-v2-alert-icon">{'\u26A0'}</span>
          <span>{pollError}</span>
        </div>
      )}

      <div className="auth-v2-alert auth-v2-alert-info" style={{ textAlign: 'left' }}>
        <span className="auth-v2-alert-icon">{'\u2139'}</span>
        <div>
          <strong>What happens next:</strong>
          <ul style={{ marginTop: '8px', paddingLeft: '20px', fontSize: '13px' }}>
            <li>Your profile will be reviewed by Admin / Super Admin</li>
            <li>Approval typically takes 24-48 hours</li>
            <li>You'll receive an email once approved</li>
          </ul>
        </div>
      </div>

      <button onClick={handleManualCheck} disabled={checking} className="auth-v2-btn-primary">
        <span style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '8px' }}>
          <ArrowPathIcon style={{ width: '20px', height: '20px', animation: checking ? 'spin 1s linear infinite' : 'none' }} />
          {checking ? 'Checking...' : 'Refresh Status'}
        </span>
      </button>

      <button
        onClick={() => { window.location.href = SUPPORT_MAILTO; }}
        className="auth-v2-btn-secondary"
        style={{ marginBottom: '12px' }}
      >
        <span style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '8px' }}>
          <EnvelopeIcon style={{ width: '20px', height: '20px' }} />
          Contact Support ({SUPPORT_EMAIL})
        </span>
      </button>

      <button
        onClick={handleLogout}
        style={{ width: '100%', background: 'transparent', color: 'var(--fc-text-muted)', border: 'none', fontSize: '14px', fontWeight: 600, cursor: 'pointer', padding: '12px', display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '8px' }}
      >
        <ArrowRightOnRectangleIcon style={{ width: '20px', height: '20px' }} />
        Sign Out
      </button>

      <p style={{ fontSize: '12px', color: 'var(--fc-text-muted)', textAlign: 'center', marginTop: '16px' }}>
        Auto-refreshing in {countdown}s
      </p>
    </AuthLayout>
  );
}
