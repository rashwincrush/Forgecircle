import React, { useState } from 'react';
import { useSearchParams, Link, Navigate } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import { Breadcrumbs } from '../components/common/Breadcrumbs';
import { Check, ArrowRight, Loader2, ShieldCheck, Send, Ticket } from 'lucide-react';
import { cn } from '../lib/utils';
import { useAuth } from '../contexts/AuthContext';
import { isAdminLike } from '../utils/roles';
import { createSupportTicket } from '../api/support';

const PLANS = {
  plus: {
    name: 'Alumni Plus',
    price: '$9',
    period: '/month',
    description: 'Unlock mentorship, priority alerts, and advanced features.',
    features: [
      'Mentorship program access',
      'Priority job alerts',
      'Advanced directory filters',
      'Profile analytics',
      'Direct messaging',
      'Early access to events',
    ],
  },
  employer_pro: {
    name: 'Employer Pro',
    price: '$49',
    period: '/month',
    description: 'For employers hiring at scale. Post unlimited jobs and manage candidates.',
    features: [
      'Unlimited job postings',
      'Candidate pipeline (Kanban)',
      'Offer letter management',
      'Hiring team collaboration (up to 5 seats)',
      'AI job posting assistant',
      'Priority applicant alerts',
      'Company profile branding',
    ],
  },
  employer_enterprise: {
    name: 'Employer Enterprise',
    price: 'Custom',
    period: '',
    description: 'For large employers and staffing agencies. Contact us for volume pricing.',
    features: [
      'Everything in Employer Pro',
      'Unlimited hiring team seats',
      'Bulk candidate import/export',
      'Advanced analytics & reports',
      'API access for ATS integration',
      'Dedicated account manager',
      'Custom hiring workflows',
    ],
  },
  enterprise: {
    name: 'Institution Enterprise',
    price: 'Custom',
    period: '',
    description: 'For institutions. Contact us for a tailored plan.',
    features: [
      'CSS branding (custom domain on roadmap)',
      'Admin analytics dashboard',
      'Bulk user imports',
      'Dedicated support',
      'SSO-ready (requires Supabase Enterprise plan)',
      'Uptime target (formal SLA on roadmap)',
    ],
  },
};

export default function PlanUpgradePage() {
  const [searchParams] = useSearchParams();
  const planKey = searchParams.get('plan') || 'plus';
  const plan = PLANS[planKey] || PLANS.plus;
  const { user, profile, getUserRole } = useAuth();

  const [loading, setLoading] = useState(false);
  const [submitted, setSubmitted] = useState(false);
  const [ticketRef, setTicketRef] = useState(null);
  const [reason, setReason] = useState('');

  if (isAdminLike(getUserRole?.())) {
    return <Navigate to="/dashboard" replace />;
  }

  const handleRequestUpgrade = async () => {
    if (!user?.id) {
      toast.error('Please log in to request an upgrade.');
      return;
    }

    setLoading(true);
    try {
      const result = await createSupportTicket({
        ticket_type: 'payment_issue',
        subject: `Upgrade request: ${plan.name}`,
        description: `User ${profile?.full_name || user.email} (ID: ${user.id}) requested upgrade to ${plan.name}.\n\nReason: ${reason.trim() || 'No reason provided.'}`,
        page: '/plan-upgrade',
        module: 'billing',
        severity: 'medium',
      });

      setTicketRef(result?.ticket_number || result?.id || 'SUBMITTED');
      setSubmitted(true);
      toast.success('Upgrade request submitted successfully.');
    } catch (err) {
      const message = err?.message || 'Failed to submit upgrade request. Please try again or contact support.';
      toast.error(message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="max-w-2xl mx-auto">
      <Breadcrumbs items={[{ label: 'Pricing', href: '/pricing' }, { label: 'Upgrade' }]} />

      <div className="bg-white rounded-xl border border-gray-200 p-6 sm:p-8">
        <div className="flex items-center gap-3 mb-4">
          <div className="w-10 h-10 bg-ocean-100 rounded-full flex items-center justify-center">
            <ShieldCheck className="w-5 h-5 text-ocean-600" />
          </div>
          <div>
            <h1 className="text-xl font-bold text-gray-900">Upgrade to {plan.name}</h1>
            <p className="text-sm text-gray-600">{plan.description}</p>
          </div>
        </div>

        <div className="flex items-baseline gap-2 mb-6 pb-6 border-b border-gray-100">
          <span className="text-3xl font-bold text-gray-900">{plan.price}</span>
          <span className="text-gray-500">{plan.period}</span>
        </div>

        <ul className="space-y-3 mb-8">
          {plan.features.map((feature) => (
            <li key={feature} className="flex items-start gap-2 text-sm text-gray-700">
              <Check className="w-4 h-4 text-green-600 flex-shrink-0 mt-0.5" />
              {feature}
            </li>
          ))}
        </ul>

        {submitted ? (
          <div className="bg-green-50 border border-green-200 rounded-lg p-5 text-center">
            <div className="w-10 h-10 bg-green-100 rounded-full flex items-center justify-center mx-auto mb-3">
              <Ticket className="w-5 h-5 text-green-600" />
            </div>
            <h3 className="text-lg font-semibold text-green-800 mb-1">Request Submitted</h3>
            <p className="text-sm text-green-700 mb-2">
              Your upgrade request to <strong>{plan.name}</strong> has been sent to our team.
            </p>
            {ticketRef && (
              <p className="text-sm text-green-700 mb-3">
                Reference: <code className="bg-green-100 px-1.5 py-0.5 rounded text-green-900 font-mono text-xs">{ticketRef}</code>
              </p>
            )}
            <p className="text-xs text-green-600">
              We will review your request and get back to you within 1-2 business days.
            </p>
            <Link
              to="/dashboard"
              className="mt-4 inline-flex items-center gap-1.5 text-sm font-medium text-green-700 hover:text-green-900 transition-colors"
            >
              <ArrowRight className="w-3.5 h-3.5" />
              Go to Dashboard
            </Link>
          </div>
        ) : (
          <div className="space-y-4">
            {planKey === 'enterprise' ? (
              <div className="bg-gray-50 border border-gray-200 rounded-lg p-4 text-center">
                <p className="text-sm text-gray-600 mb-3">
                  Enterprise plans are tailored to your institution. Reach out to discuss pricing and onboarding.
                </p>
                <Link
                  to="/contact"
                  className="inline-flex items-center justify-center gap-2 px-4 py-2.5 rounded-lg text-sm font-medium bg-ocean-600 text-white hover:bg-ocean-700 transition-colors"
                >
                  <Send className="w-4 h-4" />
                  Contact Sales
                </Link>
              </div>
            ) : (
              <>
                <div className="bg-amber-50 border border-amber-200 rounded-lg p-4">
                  <p className="text-sm text-amber-800">
                    <strong>Note:</strong> Online payment is not yet available. Submit a request and our team will enable your plan.
                  </p>
                </div>

                <div>
                  <label htmlFor="upgrade-reason" className="block text-sm font-medium text-gray-700 mb-1.5">
                    Reason for upgrade <span className="text-gray-400">(optional)</span>
                  </label>
                  <textarea
                    id="upgrade-reason"
                    rows={3}
                    value={reason}
                    onChange={(e) => setReason(e.target.value)}
                    placeholder="Tell us why you want to upgrade..."
                    className="w-full px-3 py-2 rounded-lg border border-gray-300 text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500 resize-none"
                  />
                </div>

                <button
                  onClick={handleRequestUpgrade}
                  disabled={loading || !user?.id}
                  className={cn(
                    'w-full inline-flex items-center justify-center gap-2 px-4 py-3 rounded-lg text-sm font-medium transition-colors',
                    'bg-ocean-600 text-white hover:bg-ocean-700 disabled:opacity-50 disabled:cursor-not-allowed'
                  )}
                >
                  {loading ? <Loader2 className="w-4 h-4 animate-spin" /> : <Send className="w-4 h-4" />}
                  Request Upgrade
                </button>
              </>
            )}

            <Link
              to="/pricing"
              className="block w-full text-center px-4 py-2 text-sm text-gray-600 hover:text-gray-900 transition-colors"
            >
              Back to all plans
            </Link>
          </div>
        )}
      </div>
    </div>
  );
}
