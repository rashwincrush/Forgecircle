import React from 'react';
import { ShieldCheckIcon } from '@heroicons/react/24/outline';

// 2FA UI placeholder — backend edge functions not yet implemented.
// Re-enable when generate-2fa-secret, verify-2fa-code, and
// generate-recovery-keys edge functions are built.
const TwoFactorAuth = () => {
  return (
    <div className="max-w-3xl mx-auto p-6 bg-white rounded-lg shadow-md">
      <div className="flex items-center justify-between mb-6">
        <h2 className="text-2xl font-bold text-gray-800 flex items-center">
          <ShieldCheckIcon className="w-6 h-6 mr-2 text-ocean-600" />
          Two-Factor Authentication
        </h2>
        <span className="px-3 py-1 text-sm font-medium bg-gray-100 text-gray-500 rounded-full">
          Coming Soon
        </span>
      </div>

      <div className="mb-6 p-4 bg-gray-50 rounded-md">
        <h3 className="text-lg font-medium text-gray-800 mb-2">What is Two-Factor Authentication?</h3>
        <p className="text-gray-600">
          Two-factor authentication adds an extra layer of security to your account. In addition to your password,
          you'll need to enter a verification code from an authenticator app on your phone when signing in.
        </p>
      </div>

      <div className="p-4 bg-blue-50 border border-blue-200 rounded-md">
        <p className="text-blue-700 text-center">
          Two-factor authentication is not yet available. It will be enabled in a future update.
        </p>
      </div>
    </div>
  );
};

export default TwoFactorAuth;