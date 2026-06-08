import React, { useState } from 'react';
import { useSearchParams, Link } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import { Breadcrumbs } from '../components/ui/Breadcrumbs';
import { Check, ArrowRight, Loader2, ShieldCheck } from 'lucide-react';
import { cn } from '../lib/utils';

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
  enterprise: {
    name: 'Enterprise',
    price: 'Custom',
    period: '',
    description: 'For institutions. Contact us for a tailored plan.',
    features: [
      'Custom branding',
      'Admin analytics dashboard',
      'Bulk user imports',
      'Dedicated support',
      'SSO integration',
      'SLA guarantee',
    ],
  },
};

export default function PlanUpgradePage() {
  const [searchParams] = useSearchParams();
  const planKey = searchParams.get('plan') || 'plus';
  const plan = PLANS[planKey] || PLANS.plus;
  const [loading, setLoading] = useState(false);

  const handleUpgrade = async () => {
    setLoading(true);
    // Simulate payment flow
    await new Promise((r) => setTimeout(r, 1500));
    toast.success('Redirecting to payment...');
    setLoading(false);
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

        <div className="space-y-3">
          <button
            onClick={handleUpgrade}
            disabled={loading || planKey === 'enterprise'}
            className={cn(
              'w-full inline-flex items-center justify-center gap-2 px-4 py-3 rounded-lg text-sm font-medium transition-colors',
              planKey === 'enterprise'
                ? 'bg-gray-100 text-gray-400 cursor-not-allowed'
                : 'bg-ocean-600 text-white hover:bg-ocean-700 disabled:opacity-50'
            )}
          >
            {loading ? <Loader2 className="w-4 h-4 animate-spin" /> : <ArrowRight className="w-4 h-4" />}
            {planKey === 'enterprise' ? 'Contact Sales via /contact' : `Upgrade to ${plan.name}`}
          </button>
          <Link
            to="/pricing"
            className="block w-full text-center px-4 py-2 text-sm text-gray-600 hover:text-gray-900 transition-colors"
          >
            Back to all plans
          </Link>
        </div>
      </div>
    </div>
  );
}
