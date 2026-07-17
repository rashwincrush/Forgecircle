import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import { ArrowPathIcon, EnvelopeIcon, ArrowRightOnRectangleIcon } from '@heroicons/react/24/outline';
import toast from 'react-hot-toast';
import AuthLayout from './AuthLayout';
import { SUPPORT_EMAIL, SUPPORT_MAILTO } from '../../constants/support';
import './authV2.css';

export default function ApprovalPendingScreen() {
  const navigate = useNavigate();
  const [checking, setChecking] = useState(false);

  useEffect(() => {
    const interval = setInterval(() => {
      checkApproval();
    }, 30000);
    return () => clearInterval(interval);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const checkApproval = async () => {
    setChecking(true);
    try {
      const { data: { user } } = await supabase.auth.getUser();
      if (!user) {
        navigate('/login');
        return;
      }

      // Use the SECURITY DEFINER RPC (same as AuthContext) because direct
      // select on profiles fails with CLS "permission denied for table profiles"
      const { data: rpcData, error: profileErr } = await supabase
        .rpc('get_my_profile_full');
      const profile = Array.isArray(rpcData) ? rpcData[0] : rpcData;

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
        const role = profile?.role;
        const roleAwareComplete =
          role === 'employer' ? employerComplete :
          role === 'student' ? studentComplete :
          alumniComplete;

        if (!profile?.is_profile_complete && !roleAwareComplete) {
          window.location.href = '/onboarding';
        } else {
          window.location.href = '/dashboard';
        }
      }
    } catch (err) {
      // Silent fail
    } finally {
      setChecking(false);
    }
  };

  const handleLogout = async () => {
    await supabase.auth.signOut();
    navigate('/login');
  };

  return (
    <AuthLayout
      tagline="Your account is pending approval from the institution admin."
      currentStep={4}
    >
      <div className="auth-v2-status-icon pending">{'\u231B'}</div>
      <h1>Awaiting approval</h1>
      <p className="auth-v2-subtitle">
        Thank you for registering! Your account is currently under review by our admin team.
      </p>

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

      <button onClick={checkApproval} disabled={checking} className="auth-v2-btn-primary">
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
        Auto-refreshing every 30 seconds
      </p>
    </AuthLayout>
  );
}
