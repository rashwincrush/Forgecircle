import logger from '../../utils/logger';
import React, { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import { SUPPORT_EMAIL, SUPPORT_MAILTO } from '../../constants/support';
import AuthLayout from './AuthLayout';
import './authV2.css';

const RejectionPage = () => {
  const navigate = useNavigate();
  const [rejectionReason, setRejectionReason] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    const fetchRejectionReason = async () => {
      try {
        const { data: { session } } = await supabase.auth.getSession();
        if (!session) {
          navigate('/login');
          return;
        }

        // Use the SECURITY DEFINER RPC (same as AuthContext) because direct
        // select on profiles fails with CLS "permission denied for table profiles"
        const { data: rpcData, error } = await supabase
          .rpc('get_my_profile_full');
        const data = Array.isArray(rpcData) ? rpcData[0] : rpcData;

        if (error) throw error;
        setRejectionReason(data.rejection_reason || 'Your registration was rejected by an administrator.');
      } catch (err) {
        logger.error('Error fetching rejection reason:', err);
        setError('Unable to fetch rejection details.');
      } finally {
        setLoading(false);
      }
    };
    fetchRejectionReason();
  }, [navigate]);

  const handleLogout = async () => {
    await supabase.auth.signOut();
    navigate('/login');
  };

  if (loading) {
    return (
      <AuthLayout tagline="" currentStep={null} showFlow={false}>
        <h1>Loading...</h1>
      </AuthLayout>
    );
  }

  return (
    <AuthLayout
      tagline="Your account registration was not approved."
      currentStep={4}
    >
      <div className="auth-v2-status-icon rejected" data-testid="rejection-page">{'\u2715'}</div>
      <h1>Account rejected</h1>
      <p className="auth-v2-subtitle">Your registration could not be approved at this time.</p>

      <div className="auth-v2-alert auth-v2-alert-error" data-testid="rejection-message" style={{ textAlign: 'left' }}>
        <span className="auth-v2-alert-icon">{'\u26A0'}</span>
        <div>
          <strong>Reason:</strong>
          <br />
          {error || rejectionReason}
        </div>
      </div>

      <div className="auth-v2-alert auth-v2-alert-info" style={{ textAlign: 'left' }}>
        <span className="auth-v2-alert-icon">{'\u2139'}</span>
        <span>
          If you believe this is a mistake, please contact{' '}
          <a href={SUPPORT_MAILTO} style={{ color: '#0D9488', fontWeight: 700 }}>{SUPPORT_EMAIL}</a>.
        </span>
      </div>

      <button onClick={handleLogout} className="auth-v2-btn-primary">
        Sign Out
      </button>
    </AuthLayout>
  );
};

export default RejectionPage;
