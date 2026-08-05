import React, { lazy } from 'react';
import { Routes, Route, Navigate } from 'react-router-dom';

// Public (unauthenticated) page components
const LandingPage = lazy(() => import('../components/Landing/LandingPage'));
const Login = lazy(() => import('../components/Auth/Login'));
const LoggedOut = lazy(() => import('../components/Auth/LoggedOut'));
const EnhancedRegister = lazy(() => import('../components/Auth/EnhancedRegister'));
const ForgotPassword = lazy(() => import('../components/Auth/ForgotPassword'));
const UpdatePassword = lazy(() => import('../components/Auth/UpdatePassword'));
const AuthCallback = lazy(() => import('../components/Auth/AuthCallback'));
const VerifyEmailPage = lazy(() => import('../components/Auth/VerifyEmailPage'));
const AcceptInvitePage = lazy(() => import('../components/Auth/AcceptInvitePageNew'));
const TermsOfService = lazy(() => import('../pages/TermsOfService'));
const PrivacyPolicy = lazy(() => import('../pages/PrivacyPolicy'));
const PrivacyCenter = lazy(() => import('../pages/PrivacyCenter'));
const AboutPage = lazy(() => import('../pages/AboutPage'));
const HelpCenter = lazy(() => import('../pages/HelpCenter'));
const ContactUs = lazy(() => import('../pages/ContactUs'));
const ExplorePage = lazy(() => import('../pages/ExplorePage'));
const SandboxRoute = lazy(() => import('./SandboxRoute'));
const InstituteLandingPage = lazy(() => import('../components/Institute/InstituteLandingPage'));
const DesignerUploadPage = lazy(() => import('../components/Designer/DesignerUploadPage'));

/**
 * PublicRoutes — rendered when the user is NOT authenticated.
 * All routes in this module are public (no auth required).
 */
export default function PublicRoutes() {
  return (
    <Routes>
      <Route path="/" element={<LandingPage />} />
      <Route path="/home" element={<LandingPage />} />
      <Route path="/login" element={<Login />} />
      <Route path="/logged-out" element={<LoggedOut />} />
      <Route path="/forgot-password" element={<ForgotPassword />} />
      <Route path="/register" element={<EnhancedRegister />} />
      <Route path="/accept-invite" element={<AcceptInvitePage />} />
      <Route path="/verify-email" element={<VerifyEmailPage />} />
      <Route path="/terms-of-service" element={<TermsOfService />} />
      <Route path="/privacy-policy" element={<PrivacyPolicy />} />
      <Route path="/privacy-center" element={<PrivacyCenter />} />
      <Route path="/help" element={<HelpCenter />} />
      <Route path="/contact" element={<ContactUs />} />
      {/* Explore ForgeCircle sandbox — public, no auth required */}
      <Route path="/explore" element={<ExplorePage />} />
      {/* Sandbox experience — public but requires session param */}
      <Route path="/sandbox" element={<SandboxRoute />} />
      {/* Legacy networking group routes removed; use /groups instead */}
      <Route path="/update-password" element={<UpdatePassword />} />
      <Route path="/auth/callback" element={<AuthCallback />} />
      <Route path="/directory" element={<Navigate to="/login" replace />} />
      <Route path="/events" element={<Navigate to="/login" replace />} />
      <Route path="/events/*" element={<Navigate to="/login" replace />} />
      <Route path="/jobs" element={<Navigate to="/login" replace />} />
      <Route path="/jobs/*" element={<Navigate to="/login" replace />} />
      <Route path="/mentorship" element={<Navigate to="/login" replace />} />
      <Route path="/mentorship/*" element={<Navigate to="/login" replace />} />
      <Route path="/admin/*" element={<Navigate to="/login" replace />} />
      {/* P1 fix: /dashboard must redirect to /logged-out (not /) when unauthenticated,
          so users who just signed out see the confirmation page, not the landing page. */}
      <Route path="/dashboard" element={<Navigate to="/logged-out" replace />} />
      <Route path="/dashboard/*" element={<Navigate to="/logged-out" replace />} />
      {/* Preview routes removed — security: were public without auth */}
      <Route path="/about" element={<AboutPage />} />
      {/* Self-serve institution signup blocked — redirect to /explore sandbox */}
      <Route path="/institution/signup" element={<Navigate to="/explore" replace />} />
      {/* Institute public landing page — subdomain or path-based */}
      <Route path="/institute/:slug" element={<InstituteLandingPage />} />
      {/* Designer upload portal — external designers submit landing page designs via token */}
      <Route path="/designer-upload/:token" element={<DesignerUploadPage />} />
      <Route path="*" element={<Navigate to="/" />} />
    </Routes>
  );
}
