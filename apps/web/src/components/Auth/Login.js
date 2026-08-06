import logger from '../../utils/logger';
import React, { useState, useEffect } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, Navigate, useNavigate } from 'react-router-dom';
import { EyeIcon, EyeSlashIcon } from '@heroicons/react/24/outline';
import { signInWithEmail, signInWithGoogle, signInWithLinkedIn } from '../../utils/supabase';
import {
  checkAccountLockout,
  getFailedLoginAttempts,
  recordFailedLogin,
  logSecurityEvent,
  clearFailedLogins,
} from '../../api/auth';
import { getFriendlyErrorMessage } from '../../utils/errors';
import { useAuth } from '../../contexts/AuthContext';
import { getRoleHomePath } from '../../utils/roleRouting';
import AuthLayout from './AuthLayout';
import './authV2.css';

const Login = () => {
  const { t } = useTranslation();
  const { user, loading: authLoading, appContext, getUserRole } = useAuth();
  const navigate = useNavigate();

  // Canonical post-login redirect: wait for AuthContext to load get_app_context(),
  // then use getUserRole() (which uses canonical platform_role / tenant_role).
  // This fixes hybrid platform_admin users landing on /admin-dashboard because
  // user_metadata.role was the tenant role.
  useEffect(() => {
    if (user && !authLoading && appContext) {
      const canonicalRole = getUserRole();
      const homePath = getRoleHomePath(canonicalRole);
      if (homePath && homePath !== window.location.pathname) {
        navigate(homePath, { replace: true });
      }
    }
  }, [user, authLoading, appContext, getUserRole, navigate]);
  const [formData, setFormData] = useState({
    email: '',
    password: '',
    otpCode: '',
  });
  const [showPassword, setShowPassword] = useState(false);
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState('');
  const [requiresTwoFactor, setRequiresTwoFactor] = useState(false);

  const isTestMode = new URLSearchParams(window.location.search).has('test-mode');

  const handleSubmit = async (e) => {
    e.preventDefault();
    setIsLoading(true);
    setError('');

    const email = formData.email;

    // --- Lockout check before attempting login ---
    // P1-SEC: Use check_account_lockout RPC for server-side lockout verification
    // Falls back to direct table query if RPC is unavailable
    try {
      const lockoutData = await checkAccountLockout(email);

      if (lockoutData?.is_locked) {
        const minutesLeft = Math.ceil(lockoutData.remaining_seconds / 60);
        setError(
          t('auth.lockoutMessage', { count: minutesLeft })
        );
        setIsLoading(false);
        return;
      }
    } catch (lockoutErr) {
      // Fallback: direct table query if RPC is not available
      logger.warn('check_account_lockout RPC failed, trying direct query:', lockoutErr);
      try {
        const lockoutData = await getFailedLoginAttempts(email, true);

        if (lockoutData?.locked_until) {
          const lockedUntil = new Date(lockoutData.locked_until);
          const minutesLeft = Math.ceil((lockedUntil - new Date()) / 60000);
          setError(
            t('auth.lockoutMessage', { count: minutesLeft })
          );
          setIsLoading(false);
          return;
        }
      } catch (fallbackErr) {
        // T1-F007 FIX: Fail closed — if lockout check fails completely, block login
        // rather than allowing it without lockout protection.
        logger.error('Lockout check failed completely:', fallbackErr);
        setError('Unable to verify account status. Please try again in a moment.');
        setIsLoading(false);
        return;
      }
    }

    try {
      const { data, error, requiresTwoFactor: requires2FA } = await signInWithEmail(
        email,
        formData.password,
        requiresTwoFactor ? formData.otpCode : null
      );

      if (requires2FA) {
        setRequiresTwoFactor(true);
        setError(t('auth.otpRequired'));
        setIsLoading(false);
        return;
      }

      if (error) {
        logger.error('Supabase sign-in error:', error);
        setError(getFriendlyErrorMessage(error, 'Sign-in failed. Please try again.'));

        // --- Record failed login attempt for brute force protection ---
        try {
          await recordFailedLogin(email, navigator.userAgent);
        } catch (recordErr) {
          // Silent fail — don't block the error display
          logger.warn('Failed to record failed login attempt:', recordErr);
        }

        // --- Log failed login to security_events ---
        try {
          await logSecurityEvent({
            event_type: 'failed_login',
            severity: 'medium',
            details: { email },
            user_agent: navigator.userAgent,
          });
        } catch (secEventErr) {
          // Silent fail — don't block the error display
          logger.warn('Failed to log security event:', secEventErr);
        }

        setIsLoading(false);
        return;
      }

      if (data.user) {
        logger.log('Login successful, redirecting...');

        // --- Clear failed login attempts on successful login ---
        try {
          await clearFailedLogins(email);
        } catch (clearErr) {
          // Silent fail — don't block the redirect
          logger.warn('Failed to clear failed login attempts:', clearErr);
        }

        // AuthContext will load get_app_context() and trigger the useEffect above.
        // That effect uses getUserRole() (canonical platform/tenant role) and getRoleHomePath().
        setIsLoading(false);
        return;
      }
    } catch (err) {
      setError(t('auth.unexpectedError'));
      logger.error('Login error:', err);
      setIsLoading(false);
    }
  };

  const handleGoogleLogin = async () => {
    setError('');
    setIsLoading(true);
    try {
      const { error } = await signInWithGoogle();
      if (error) {
        setError(getFriendlyErrorMessage(error, 'Failed to sign in with Google. Please try again.'));
        setIsLoading(false);
        return;
      }
    } catch (err) {
      setError(t('auth.failedGoogle'));
      logger.error('Google login error:', err);
      setIsLoading(false);
    }
  };

  const handleLinkedInLogin = async () => {
    setError('');
    setIsLoading(true);
    try {
      const { error } = await signInWithLinkedIn();
      if (error) {
        setError(getFriendlyErrorMessage(error, 'Failed to sign in with LinkedIn. Please try again.'));
        setIsLoading(false);
        return;
      }
    } catch (err) {
      setError(t('auth.failedLinkedIn'));
      logger.error('LinkedIn login error:', err);
      setIsLoading(false);
    }
  };

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData(prev => ({ ...prev, [name]: value }));
  };

  if (user && !authLoading && appContext && !isTestMode) {
    const homePath = getRoleHomePath(getUserRole());
    return <Navigate to={homePath} replace />;
  }

  return (
    <AuthLayout
      tagline={t('auth.tagline')}
      currentStep={3}
    >
      <h1>{t('auth.welcomeBack')}</h1>
      <p className="auth-v2-subtitle">{t('auth.loginSubtitle')}</p>

      {error && (
        <div className="auth-v2-alert auth-v2-alert-error" data-testid="login-error-message" role="alert">
          <span className="auth-v2-alert-icon">{'\u26A0'}</span>
          <span>{error}</span>
        </div>
      )}

      <form onSubmit={handleSubmit}>
        <div className="auth-v2-field">
          <label className="auth-v2-label" htmlFor="email">{t('auth.emailAddress')}</label>
          <input
            id="email"
            name="email"
            type="email"
            autoComplete="email"
            required
            value={formData.email}
            onChange={handleChange}
            data-testid="login-email-input"
            className="auth-v2-input"
            placeholder={t('auth.emailPlaceholder')}
          />
        </div>

        <div className="auth-v2-field">
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '8px' }}>
            <label className="auth-v2-label" htmlFor="password" style={{ margin: 0 }}>{t('auth.password')}</label>
            <Link to="/forgot-password" className="auth-v2-link">{t('auth.forgotPassword')}</Link>
          </div>
          <div style={{ position: 'relative' }}>
            <input
              id="password"
              name="password"
              type={showPassword ? 'text' : 'password'}
              autoComplete="current-password"
              required
              value={formData.password}
              onChange={handleChange}
              data-testid="login-password-input"
              className="auth-v2-input"
              placeholder={t('auth.passwordPlaceholder')}
              style={{ paddingRight: '48px' }}
            />
            <button
              type="button"
              aria-label={showPassword ? t('auth.hidePassword') : t('auth.showPassword')}
              onClick={() => setShowPassword(!showPassword)}
              style={{
                position: 'absolute', right: '12px', top: '50%', transform: 'translateY(-50%)',
                background: 'none', border: 'none', cursor: 'pointer', color: '#94A3B8',
              }}
            >
              {showPassword ? <EyeSlashIcon style={{ width: '20px', height: '20px' }} /> : <EyeIcon style={{ width: '20px', height: '20px' }} />}
            </button>
          </div>
        </div>

        {requiresTwoFactor && (
          <div className="auth-v2-field">
            <label className="auth-v2-label" htmlFor="otpCode">{t('auth.verificationCode')}</label>
            <input
              id="otpCode"
              name="otpCode"
              type="text"
              required
              value={formData.otpCode}
              onChange={handleChange}
              className="auth-v2-input"
              placeholder={t('auth.otpPlaceholder')}
              autoComplete="one-time-code"
              inputMode="numeric"
              pattern="[0-9]*"
              maxLength="6"
            />
            <div className="auth-v2-hint">{t('auth.otpHint')}</div>
          </div>
        )}

        <div className="auth-v2-alert auth-v2-alert-info" style={{ marginBottom: '16px' }}>
          <span className="auth-v2-alert-icon">{'\u2139'}</span>
          <span style={{ fontSize: '12px' }}>{t('auth.loginChecksInfo')}</span>
        </div>

        <button type="submit" data-testid="login-submit-button" disabled={isLoading} className="auth-v2-btn-primary">
          {isLoading ? (
            <span style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '8px' }}>
              <span style={{ width: '16px', height: '16px', border: '2px solid #fff', borderTopColor: 'transparent', borderRadius: '50%', animation: 'spin 1s linear infinite', display: 'inline-block' }} />
              {t('auth.signingIn')}
            </span>
          ) : requiresTwoFactor ? t('auth.verifyCode') : t('auth.login')}
        </button>
      </form>

      <div className="auth-v2-divider">{t('auth.or')}</div>

      <button onClick={handleGoogleLogin} disabled={isLoading} className="auth-v2-btn-secondary" style={{ marginBottom: '12px' }}>
        <span style={{ display: 'inline-flex', alignItems: 'center', gap: '8px' }}>
          {isLoading ? (
            <span style={{ width: '16px', height: '16px', border: '2px solid var(--fc-text-muted, #64748B)', borderTopColor: 'transparent', borderRadius: '50%', animation: 'spin 1s linear infinite', display: 'inline-block' }} />
          ) : (
            <svg width="20" height="20" viewBox="0 0 24 24">
              <path fill="#4285F4" d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z"/>
              <path fill="#34A853" d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z"/>
              <path fill="#FBBC05" d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.07H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.93l2.85-2.22.81-.62z"/>
              <path fill="#EA4335" d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84c.87-2.6 3.3-4.53 6.16-4.53z"/>
            </svg>
          )}
          {isLoading ? t('auth.connecting') : t('auth.loginWithGoogle')}
        </span>
      </button>

      <button onClick={handleLinkedInLogin} disabled={isLoading} className="auth-v2-btn-secondary">
        <span style={{ display: 'inline-flex', alignItems: 'center', gap: '8px' }}>
          {isLoading ? (
            <span style={{ width: '16px', height: '16px', border: '2px solid var(--fc-text-muted, #64748B)', borderTopColor: 'transparent', borderRadius: '50%', animation: 'spin 1s linear infinite', display: 'inline-block' }} />
          ) : (
            <svg width="20" height="20" fill="#0077B5" viewBox="0 0 24 24">
              <path d="M20.447 20.452h-3.554v-5.569c0-1.328-.027-3.037-1.852-3.037-1.853 0-2.136 1.445-2.136 2.939v5.667H9.351V9h3.414v1.561h.046c.477-.9 1.637-1.85 3.37-1.85 3.601 0 4.267 2.37 4.267 5.455v6.286zM5.337 7.433c-1.144 0-2.063-.926-2.063-2.065 0-1.138.92-2.063 2.063-2.063 1.14 0 2.064.925 2.064 2.063 0 1.139-.925 2.065-2.064 2.065zm1.782 13.019H3.555V9h3.564v11.452zM22.225 0H1.771C.792 0 0 .774 0 1.729v20.542C0 23.227.792 24 1.771 24h20.451C23.2 24 24 23.227 24 22.271V1.729C24 .774 23.2 0 22.222 0h.003z"/>
            </svg>
          )}
          {isLoading ? t('auth.connecting') : t('auth.continueWithLinkedIn')}
        </span>
      </button>

      <div className="auth-v2-footer">
        {t('auth.dontHaveAccount')} <Link to="/register">{t('auth.signup')}</Link>
      </div>
    </AuthLayout>
  );
};

export default Login;
