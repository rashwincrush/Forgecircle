import React, { lazy } from 'react';
import { Route, useNavigate } from 'react-router-dom';
import { useFeatureFlagChecker } from '../hooks/useFeatureFlag';
import ProtectedRoute from '../components/Auth/ProtectedRoute';
import { ErrorBoundary } from '../components/shared/ErrorBoundary';
import { FeatureUnavailable } from '../components/shared';

// Support / news / notifications components
const NotificationsPage = lazy(() => import('../components/Notifications/NotificationsPage'));
const NewsPage = lazy(() => import('../pages/NewsPage'));
const NewsDetailPage = lazy(() => import('../pages/NewsDetailPage'));
const PricingPage = lazy(() => import('../pages/PricingPage'));
const PlanUpgradePage = lazy(() => import('../pages/PlanUpgradePage'));
const SupportTicketForm = lazy(() => import('../components/support/SupportTicketForm'));

function CreateSupportTicketPage() {
  const navigate = useNavigate();
  return (
    <div className="max-w-2xl mx-auto p-6">
      <h1 className="text-2xl font-bold mb-6">Create Support Ticket</h1>
      <SupportTicketForm onSuccess={() => navigate('/')} initialType="question" />
    </div>
  );
}

/**
 * SupportRoutes — notifications, news, pricing, and plan upgrade routes.
 */
export default function SupportRoutes() {
  const isEnabled = useFeatureFlagChecker();

  return (
    <>
      {/* Notifications route */}
      {isEnabled('notifications_enabled') && (
        <Route path="/notifications" element={<ProtectedRoute requiredPermission="access:profile_settings"><ErrorBoundary><NotificationsPage /></ErrorBoundary></ProtectedRoute>} />
      )}
      {!isEnabled('notifications_enabled') && (
        <Route path="/notifications" element={<FeatureUnavailable />} />
      )}

      {/* ForgeRouter V4: News Module */}
      {isEnabled('news_enabled') && (
        <>
          <Route path="/news" element={<ProtectedRoute requiredPermission="access:news"><NewsPage /></ProtectedRoute>} />
          <Route path="/news/:slug" element={<ProtectedRoute requiredPermission="access:news"><NewsDetailPage /></ProtectedRoute>} />
        </>
      )}
      {!isEnabled('news_enabled') && (
        <Route path="/news/*" element={<FeatureUnavailable />} />
      )}

      {/* ForgeRouter V4: Support ticket creation */}
      {isEnabled('support_assistant_enabled') && (
        <Route path="/support/new" element={<ProtectedRoute requiredPermission="access:profile_settings"><ErrorBoundary><CreateSupportTicketPage /></ErrorBoundary></ProtectedRoute>} />
      )}
      {!isEnabled('support_assistant_enabled') && (
        <Route path="/support/new" element={<FeatureUnavailable />} />
      )}

      {/* ForgeRouter V4: Pricing & Plans */}
      <Route path="/pricing" element={<PricingPage />} />
      <Route path="/plan-upgrade" element={<PlanUpgradePage />} />
    </>
  );
}
