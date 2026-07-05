import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import { ClockIcon, ArrowPathIcon, EnvelopeIcon, ArrowRightOnRectangleIcon } from '@heroicons/react/24/outline';
import toast from 'react-hot-toast';

export default function ApprovalPendingScreen() {
  const navigate = useNavigate();
  const [checking, setChecking] = useState(false);

  // Auto-refresh every 30 seconds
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
        navigate('/onboarding'); // Redirect to onboarding
      }
    } catch (err) {
      // Silent fail — user can manually refresh
    } finally {
      setChecking(false);
    }
  };

  const handleLogout = async () => {
    await supabase.auth.signOut();
    navigate('/login');
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-ocean-50 to-ocean-100 flex items-center justify-center p-4">
      <div className="max-w-md w-full bg-white rounded-2xl shadow-xl p-8 text-center">
        {/* Animated Hourglass */}
        <div className="mx-auto mb-6">
          <ClockIcon className="h-20 w-20 text-ocean-600 animate-pulse" />
        </div>

        <h1 className="text-2xl font-bold text-gray-900 mb-2">
          Your account is awaiting approval
        </h1>

        <p className="text-gray-600 mb-6">
          Thank you for registering! Your account is currently under review by our admin team.
        </p>

        <div className="bg-ocean-50 rounded-lg p-4 mb-6 text-left">
          <h3 className="font-semibold text-ocean-900 mb-2">What happens next:</h3>
          <ul className="text-sm text-ocean-700 space-y-1">
            <li>• Your profile will be reviewed by Admin / Super Admin</li>
            <li>• Approval typically takes 24-48 hours</li>
            <li>• You'll receive an email once approved</li>
          </ul>
        </div>

        <div className="space-y-3">
          <button
            onClick={checkApproval}
            disabled={checking}
            className="w-full bg-ocean-600 text-white py-3 rounded-lg font-semibold hover:bg-ocean-700 disabled:opacity-50 flex items-center justify-center gap-2"
          >
            <ArrowPathIcon className={`h-5 w-5 ${checking ? 'animate-spin' : ''}`} />
            {checking ? 'Checking...' : 'Refresh Status'}
          </button>

          <button
            onClick={() => window.location.href = 'mailto:support@alumni.network'}
            className="w-full bg-white text-ocean-600 py-3 rounded-lg font-semibold border-2 border-ocean-600 hover:bg-ocean-50 flex items-center justify-center gap-2"
          >
            <EnvelopeIcon className="h-5 w-5" />
            Contact Support
          </button>

          <button
            onClick={handleLogout}
            className="w-full text-gray-600 py-3 rounded-lg font-medium hover:text-gray-900 flex items-center justify-center gap-2"
          >
            <ArrowRightOnRectangleIcon className="h-5 w-5" />
            Sign Out
          </button>
        </div>

        <p className="text-xs text-gray-500 mt-6">
          Auto-refreshing every 30 seconds
        </p>
      </div>
    </div>
  );
}
