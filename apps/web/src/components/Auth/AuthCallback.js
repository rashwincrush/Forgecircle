import logger from '../../utils/logger';
import React, { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import LoadingSpinner from '../common/LoadingSpinner';

const AuthCallback = () => {
  const navigate = useNavigate();
  const [error, setError] = useState(null);

  useEffect(() => {
    // Process OAuth callback
    const handleAuthCallback = async () => {
      try {
        // Ensure session/JWT is fresh to avoid timing issues
        try { await supabase.auth.refreshSession(); } catch (e) { /* ignore refresh errors */ }
        const { data, error } = await supabase.auth.getSession();

        if (error) throw error;

        if (data?.session) {
          // Check if profile is complete — redirect to onboarding if not
          const userId = data.session.user?.id;
          if (userId) {
            try {
              const { data: profile } = await supabase
                .from('profiles_with_roles')
                .select('effective_role as role, approval_status, is_profile_complete, first_name, last_name, company_name, expected_graduation_year, graduation_year, degree_program')
                .eq('id', userId)
                .single();

              const role = profile?.role;
              const approvalStatus = profile?.approval_status;

              // Gate: pending/rejected users go to approval screens, NOT onboarding
              if (approvalStatus === 'pending') {
                navigate('/approval-pending', { replace: true });
                return;
              }
              if (approvalStatus === 'rejected') {
                navigate('/rejection', { replace: true });
                return;
              }

              // Approved user — check profile completeness
              const hasBasic = profile?.first_name && profile?.last_name;
              const employerComplete = hasBasic && profile?.company_name;
              const studentComplete = hasBasic && profile?.expected_graduation_year;
              const alumniComplete = hasBasic && profile?.graduation_year && profile?.degree_program;
              const roleAwareComplete =
                role === 'employer' ? employerComplete :
                role === 'student' ? studentComplete :
                alumniComplete;

              if (!profile?.is_profile_complete && !roleAwareComplete) {
                navigate('/onboarding', { replace: true });
              } else {
                navigate('/dashboard', { replace: true });
              }
            } catch (e) {
              // If profile check fails, default to onboarding (safe fallback)
              navigate('/onboarding', { replace: true });
            }
          } else {
            navigate('/onboarding', { replace: true });
          }
        } else {
          // No session, redirect to login
          navigate('/login', {
            state: {
              message: 'Authentication failed. Please try logging in again.'
            }
          });
        }
      } catch (err) {
        logger.error('Auth callback error:', err);
        setError('Authentication failed. Please try logging in again.');
      }
    };

    handleAuthCallback();
  }, [navigate]);

  if (error) {
    return (
      <div className="min-h-screen bg-ocean-50 flex flex-col items-center justify-center p-4">
        <div className="max-w-md w-full bg-white rounded-lg shadow-lg p-8 text-center">
          <h2 className="text-2xl font-bold text-red-600 mb-4">Authentication Error</h2>
          <p className="text-gray-700 mb-6">{error}</p>
          <button
            onClick={() => navigate('/login')}
            className="w-full py-2 px-4 bg-blue-600 hover:bg-blue-700 text-white font-medium rounded-md"
          >
            Return to Login
          </button>
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-ocean-50 flex items-center justify-center">
      <LoadingSpinner message="Completing authentication..." />
    </div>
  );
};

export default AuthCallback;
