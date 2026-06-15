/**
 * SSOLoginButton — Enterprise SSO entry point
 * Shows SSO login option when email domain has SSO configured.
 */
import React, { useState } from 'react';
import { useSSOAuth, checkSSORequired } from '../../hooks/useSSOAuth';

export default function SSOLoginButton({ className = '' }) {
  const [email, setEmail] = useState('');
  const [checking, setChecking] = useState(false);
  const [ssoConfig, setSSOConfig] = useState(null);
  const { loginWithSSO, loading, error } = useSSOAuth();

  const handleEmailCheck = async (e) => {
    e.preventDefault();
    if (!email.includes('@')) return;
    setChecking(true);
    const config = await checkSSORequired(email);
    setSSOConfig(config);
    setChecking(false);
    if (config.sso_required) {
      await loginWithSSO(email);
    }
  };

  return (
    <div className={`space-y-3 ${className}`}>
      <div className="relative">
        <div className="absolute inset-0 flex items-center">
          <div className="w-full border-t border-gray-300" />
        </div>
        <div className="relative flex justify-center text-sm">
          <span className="px-2 bg-white text-gray-500">Or sign in with SSO</span>
        </div>
      </div>

      <form onSubmit={handleEmailCheck} className="space-y-2">
        <input
          type="email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          placeholder="Enter your work email"
          aria-label="Work email for SSO login"
          className="w-full px-3 py-2 border border-gray-300 rounded-md text-sm focus:outline-none focus:ring-2 focus:ring-blue-500"
        />
        <button
          type="submit"
          disabled={loading || checking || !email}
          aria-label="Continue with SSO"
          className="w-full flex justify-center py-2 px-4 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 disabled:opacity-50 disabled:cursor-not-allowed"
        >
          {loading || checking ? 'Checking...' : 'Continue with SSO'}
        </button>
      </form>

      {ssoConfig && !ssoConfig.sso_required && (
        <p className="text-xs text-gray-500 text-center">
          No SSO configured for this domain. Use password login below.
        </p>
      )}

      {error && (
        <p className="text-xs text-red-600 text-center" role="alert">{error}</p>
      )}
    </div>
  );
}