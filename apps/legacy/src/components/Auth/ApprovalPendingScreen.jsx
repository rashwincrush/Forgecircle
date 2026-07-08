import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import { ArrowPathIcon, EnvelopeIcon, ArrowRightOnRectangleIcon } from '@heroicons/react/24/outline';
import toast from 'react-hot-toast';
import AuthLayout from './AuthLayout';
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

      const { data: profile } = await supabase
        .from('profiles')
        .select('approval_status, is_approved')
        .eq('id', user.id)
        .single();

      if (profile?.approval_status === 'approved' && profile?.is_approved) {
        toast.success('Your account has been approved!');
        navigate('/onboarding');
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
        onClick={() => window.location.href = 'mailto:support@alumni.network'}
        className="auth-v2-btn-secondary"
        style={{ marginBottom: '12px' }}
      >
        <span style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '8px' }}>
          <EnvelopeIcon style={{ width: '20px', height: '20px' }} />
          Contact Support
        </span>
      </button>

      <button
        onClick={handleLogout}
        style={{ width: '100%', background: 'transparent', color: '#64748B', border: 'none', fontSize: '14px', fontWeight: 600, cursor: 'pointer', padding: '12px', display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '8px' }}
      >
        <ArrowRightOnRectangleIcon style={{ width: '20px', height: '20px' }} />
        Sign Out
      </button>

      <p style={{ fontSize: '12px', color: '#94A3B8', textAlign: 'center', marginTop: '16px' }}>
        Auto-refreshing every 30 seconds
      </p>
    </AuthLayout>
  );
}
