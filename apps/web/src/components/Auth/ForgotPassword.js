import React, { useState, useEffect } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate } from 'react-router-dom';
import {
  getSecurityQuestionForEmail,
  resetPasswordForEmail,
  verifyAndResetPassword,
} from '../../api/auth';
import { EyeIcon, EyeSlashIcon, EnvelopeIcon, ShieldCheckIcon, ArrowLeftIcon } from '@heroicons/react/24/outline';
import { validatePassword } from '../../utils/passwordPolicy';
import AuthLayout from './AuthLayout';
import './authV2.css';

/**
 * ForgotPassword with dual reset paths:
 * 1. Email reset (standard Supabase flow)
 * 2. Security Question reset (new secure flow)
 */
const ForgotPassword = () => {
  const { t } = useTranslation();
  const navigate = useNavigate();

  // Step: 'email' | 'choose' | 'security_question' | 'new_password' | 'email_sent' | 'success'
  const [step, setStep] = useState('email');

  // Form state
  const [email, setEmail] = useState('');
  const [securityQuestion, setSecurityQuestion] = useState('');
  const [answer, setAnswer] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);

  // UI state
  const [loading, setLoading] = useState(false);
  const [message, setMessage] = useState('');
  const [error, setError] = useState('');
  const [remainingAttempts, setRemainingAttempts] = useState(null);
  const [lockoutUntil, setLockoutUntil] = useState(null);

  // Client-side rate limiting for password reset (defense-in-depth)
  // Cooldown is stored in component state only — resets on page reload
  const RESET_COOLDOWN_MS = 60 * 1000;
  const [resetCooldownUntil, setResetCooldownUntil] = useState(null);
  const [resetCooldownRemaining, setResetCooldownRemaining] = useState(0);

  useEffect(() => {
    if (!resetCooldownUntil) return;
    const tick = () => {
      const remaining = Math.max(0, Math.ceil((resetCooldownUntil - Date.now()) / 1000));
      setResetCooldownRemaining(remaining);
      if (remaining <= 0) {
        setResetCooldownUntil(null);
      }
    };
    tick();
    const interval = setInterval(tick, 1000);
    return () => clearInterval(interval);
  }, [resetCooldownUntil]);

  // Step 1: Submit email to check if security question exists
  const handleEmailSubmit = async (e) => {
    e.preventDefault();
    setLoading(true);
    setError('');
    setMessage('');

    try {
      const data = await getSecurityQuestionForEmail(email);

      if (data?.success && data?.has_question) {
        setSecurityQuestion(data.question);
        setStep('choose'); // Let user choose between email or security question
      } else {
        // No security question set - go straight to email option
        setStep('choose');
        setSecurityQuestion(null);
      }
    } catch (err) {
      // On error, still show choose step with email-only option
      setStep('choose');
      setSecurityQuestion(null);
      setError(t('auth.couldNotCheckSecurityQuestion'));
    } finally {
      setLoading(false);
    }
  };

  // Handle email reset (standard flow)
  const handleEmailReset = async () => {
    // Client-side cooldown check (defense-in-depth)
    if (resetCooldownUntil && resetCooldownUntil > Date.now()) return;

    setLoading(true);
    setError('');

    try {
      await resetPasswordForEmail(email, `${window.location.origin}/update-password`);

      setStep('email_sent');
      setMessage(t('auth.resetLinkSent'));
    } catch (err) {
      setError(err.message || t('auth.failedSendReset'));
    } finally {
      setLoading(false);
      // Start 60s cooldown after any reset request (success or failure)
      setResetCooldownUntil(Date.now() + RESET_COOLDOWN_MS);
    }
  };

  // Step 2+3 combined: Verify security answer AND reset password in one server call
  // Security: token never leaves the server (combined RPC eliminates plaintext token return)
  const handleSecurityAnswerAndReset = async (e) => {
    e.preventDefault();
    setError('');

    // Validate passwords match
    if (newPassword !== confirmPassword) {
      setError(t('auth.passwordsDoNotMatch'));
      return;
    }

    // Validate password policy
    const policy = validatePassword(newPassword, email);
    if (!policy.ok) {
      setError(policy.message);
      return;
    }

    setLoading(true);
    setRemainingAttempts(null);

    try {
      const data = await verifyAndResetPassword(email, answer, newPassword);

      if (data?.success) {
        setStep('success');
        setMessage(data.message || t('auth.passwordResetSuccess'));
      } else {
        setError(data?.message || t('auth.verificationFailed'));
        if (data?.remaining_attempts !== undefined) {
          setRemainingAttempts(data.remaining_attempts);
        }
        if (data?.lockout_until) {
          setLockoutUntil(new Date(data.lockout_until));
        }
        if (data?.error === 'account_locked') {
          setLockoutUntil(new Date(data.lockout_until || Date.now() + 30 * 60 * 1000));
        }
      }
    } catch (err) {
      setError(err.message || t('auth.verificationFailed'));
    } finally {
      setLoading(false);
    }
  };

  // Go back to previous step
  const handleBack = () => {
    setError('');
    setMessage('');
    if (step === 'choose') {
      setStep('email');
    } else if (step === 'security_question') {
      setStep('choose');
      setAnswer('');
    }
  };

  // Render based on current step
  const renderStep = () => {
    switch (step) {
      case 'email':
        return (
          <form className="space-y-6" onSubmit={handleEmailSubmit}>
            <div>
              <label htmlFor="email" className="block text-sm font-medium text-gray-700 mb-2">
                {t('auth.emailAddress')}
              </label>
              <input
                id="email"
                name="email"
                type="email"
                autoComplete="email"
                required
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent"
                placeholder={t('auth.enterYourEmail')}
                value={email}
                onChange={(e) => setEmail(e.target.value)}
              />
            </div>
            <button
              type="submit"
              disabled={loading || !email}
              className="w-full flex justify-center py-3 px-4 border border-transparent rounded-lg shadow-sm text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 disabled:opacity-50 transition-colors"
            >
              {loading ? t('auth.checking') : t('auth.continue')}
            </button>
          </form>
        );

      case 'choose':
        return (
          <div className="space-y-4">
            <button
              type="button"
              onClick={handleBack}
              className="flex items-center text-sm text-gray-600 hover:text-gray-800 mb-2"
            >
              <ArrowLeftIcon className="w-4 h-4 mr-1" />
              {t('auth.back')}
            </button>

            <p className="text-sm text-gray-600 mb-4">
              {t('auth.chooseResetMethod')}
            </p>

            {/* Security Question Option (now shown first) */}
            {securityQuestion && (
              <button
                type="button"
                onClick={() => setStep('security_question')}
                disabled={loading || lockoutUntil}
                className="w-full flex items-center justify-between p-4 border border-gray-300 rounded-lg hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-blue-500 transition-colors disabled:opacity-50"
              >
                <div className="flex items-center">
                  <ShieldCheckIcon className="w-6 h-6 text-green-600 mr-3" />
                  <div className="text-left">
                    <p className="font-medium text-gray-900">{t('auth.securityQuestion')}</p>
                    <p className="text-sm text-gray-500">{t('auth.securityQuestionDesc')}</p>
                  </div>
                </div>
              </button>
            )}

            {/* Email Reset Option */}
            <button
              type="button"
              onClick={handleEmailReset}
              disabled={loading || resetCooldownRemaining > 0}
              className="w-full flex items-center justify-between p-4 border border-gray-300 rounded-lg hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-blue-500 transition-colors disabled:opacity-50"
            >
              <div className="flex items-center">
                <EnvelopeIcon className="w-6 h-6 text-blue-600 mr-3" />
                <div className="text-left">
                  <p className="font-medium text-gray-900">{t('auth.emailReset')}</p>
                  <p className="text-sm text-gray-500">
                    {resetCooldownRemaining > 0
                      ? t('auth.resetCooldown', { seconds: resetCooldownRemaining })
                      : t('auth.emailResetDesc')}
                  </p>
                </div>
              </div>
              {loading && (
                <svg className="animate-spin h-5 w-5 text-blue-600" fill="none" viewBox="0 0 24 24">
                  <circle className="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4" />
                  <path className="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z" />
                </svg>
              )}
            </button>

            {!securityQuestion && (
              <div className="p-3 bg-gray-50 border border-gray-200 rounded-lg">
                <p className="text-sm text-gray-600">
                  {t('auth.noSecurityQuestion')}
                </p>
              </div>
            )}

            {lockoutUntil && lockoutUntil > new Date() && (
              <div className="p-3 bg-yellow-50 border border-yellow-200 rounded-lg">
                <p className="text-sm text-yellow-800">
                  {t('auth.securityQuestionLocked')}
                </p>
              </div>
            )}
          </div>
        );

      case 'security_question':
        return (
          <form className="space-y-6" onSubmit={handleSecurityAnswerAndReset}>
            <button
              type="button"
              onClick={handleBack}
              className="flex items-center text-sm text-gray-600 hover:text-gray-800 mb-2"
            >
              <ArrowLeftIcon className="w-4 h-4 mr-1" />
              {t('auth.back')}
            </button>

            <div className="p-3 bg-blue-50 border border-blue-200 rounded-lg">
              <p className="text-sm font-medium text-blue-800">{t('auth.securityQuestion')}:</p>
              <p className="text-blue-700">{securityQuestion}</p>
            </div>

            <div>
              <label htmlFor="answer" className="block text-sm font-medium text-gray-700 mb-2">
                {t('auth.yourAnswer')}
              </label>
              <input
                id="answer"
                name="answer"
                type="text"
                required
                autoComplete="off"
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent"
                placeholder={t('auth.enterYourAnswer')}
                value={answer}
                onChange={(e) => setAnswer(e.target.value)}
              />
              <p className="text-xs text-gray-500 mt-1">{t('auth.answerCaseInsensitive')}</p>
            </div>

            <div>
              <label htmlFor="newPassword" className="block text-sm font-medium text-gray-700 mb-2">
                {t('auth.newPassword')}
              </label>
              <div className="relative">
                <input
                  id="newPassword"
                  name="newPassword"
                  type={showPassword ? 'text' : 'password'}
                  required
                  className="w-full px-3 py-2 pr-10 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent"
                  placeholder={t('auth.enterNewPassword')}
                  value={newPassword}
                  onChange={(e) => setNewPassword(e.target.value)}
                />
                <button
                  type="button"
                  onClick={() => setShowPassword(!showPassword)}
                  className="absolute right-3 top-1/2 -translate-y-1/2 text-gray-400 hover:text-gray-600"
                >
                  {showPassword ? (
                    <EyeSlashIcon className="h-5 w-5" />
                  ) : (
                    <EyeIcon className="h-5 w-5" />
                  )}
                </button>
              </div>
            </div>

            <div>
              <label htmlFor="confirmPassword" className="block text-sm font-medium text-gray-700 mb-2">
                {t('auth.confirmNewPassword')}
              </label>
              <input
                id="confirmPassword"
                name="confirmPassword"
                type={showPassword ? 'text' : 'password'}
                required
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent"
                placeholder={t('auth.confirmNewPasswordPlaceholder')}
                value={confirmPassword}
                onChange={(e) => setConfirmPassword(e.target.value)}
              />
            </div>

            <p className="text-xs text-gray-500">
              {t('auth.passwordPolicyHint')}
            </p>

            {remainingAttempts !== null && remainingAttempts <= 2 && (
              <div className="p-2 bg-yellow-50 border border-yellow-200 rounded-lg">
                <p className="text-sm text-yellow-800">
                  {t('auth.attemptsRemaining', { count: remainingAttempts })}
                </p>
              </div>
            )}

            <button
              type="submit"
              disabled={loading || !answer || !newPassword || !confirmPassword}
              className="w-full flex justify-center py-3 px-4 border border-transparent rounded-lg shadow-sm text-sm font-medium text-white bg-green-600 hover:bg-green-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-green-500 disabled:opacity-50 transition-colors"
            >
              {loading ? t('auth.verifyingAndResetting') : t('auth.verifyAndResetPassword')}
            </button>
          </form>
        );

      case 'email_sent':
        return (
          <div className="text-center space-y-4">
            <div className="mx-auto w-12 h-12 bg-green-100 rounded-full flex items-center justify-center">
              <EnvelopeIcon className="w-6 h-6 text-green-600" />
            </div>
            <h3 className="text-lg font-medium text-gray-900">{t('auth.checkYourEmail')}</h3>
            <p className="text-gray-600">
              {message || t('auth.resetLinkSent')}
            </p>
            <p className="text-sm text-gray-500">
              {t('auth.didntReceiveEmail')}
            </p>
            <button
              type="button"
              onClick={() => {
                setStep('email');
                setMessage('');
              }}
              className="text-blue-600 hover:text-blue-700 font-medium"
            >
              {t('auth.tryAgain')}
            </button>
          </div>
        );

      case 'success':
        return (
          <div className="text-center space-y-4">
            <div className="mx-auto w-12 h-12 bg-green-100 rounded-full flex items-center justify-center">
              <ShieldCheckIcon className="w-6 h-6 text-green-600" />
            </div>
            <h3 className="text-lg font-medium text-gray-900">{t('auth.passwordResetComplete')}</h3>
            <p className="text-gray-600">
              {message || t('auth.passwordResetSuccess')}
            </p>
            <button
              type="button"
              onClick={() => navigate('/login')}
              className="w-full flex justify-center py-3 px-4 border border-transparent rounded-lg shadow-sm text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 transition-colors"
            >
              {t('auth.login')}
            </button>
          </div>
        );

      default:
        return null;
    }
  };

  // Get step title
  const getTitle = () => {
    switch (step) {
      case 'email':
        return t('auth.forgotPasswordTitle');
      case 'choose':
        return t('auth.resetYourPassword');
      case 'security_question':
        return t('auth.verifyIdentity');
      case 'new_password':
        return t('auth.setNewPassword');
      case 'email_sent':
        return t('auth.emailSent');
      case 'success':
        return t('auth.successExclamation');
      default:
        return t('auth.forgotPasswordDefault');
    }
  };

  const getSubtitle = () => {
    switch (step) {
      case 'email':
        return t('auth.enterEmailToStart');
      case 'choose':
        return t('auth.resettingPasswordFor', { email });
      case 'security_question':
        return t('auth.answerSecurityQuestion');
      case 'new_password':
        return t('auth.chooseStrongPassword');
      default:
        return '';
    }
  };

  return (
    <AuthLayout
      tagline={t('auth.forgotTagline')}
      currentStep={null}
      showFlow={false}
    >
      <h1>{getTitle()}</h1>
      {getSubtitle() && <p className="auth-v2-subtitle">{getSubtitle()}</p>}

      {error && (
        <div className="auth-v2-alert auth-v2-alert-error">
          <span className="auth-v2-alert-icon">{'\u26A0'}</span>
          <span>{error}</span>
        </div>
      )}

      {renderStep()}

      {step !== 'success' && step !== 'email_sent' && (
        <div className="auth-v2-footer">
          {t('auth.rememberPassword')} <Link to="/login">{t('auth.backToLogin')}</Link>
        </div>
      )}
    </AuthLayout>
  );
};

export default ForgotPassword;
