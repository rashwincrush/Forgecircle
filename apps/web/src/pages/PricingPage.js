import React, { useState, useEffect } from 'react';
import { Link, Navigate } from 'react-router-dom';
import { Breadcrumbs } from '../components/common/Breadcrumbs';
import { Check, Star, ArrowRight } from 'lucide-react';
import { cn } from '../lib/utils';
import { useAuth } from '../contexts/AuthContext';
import { isAdminLike } from '../utils/roles';
import { supabase } from '../utils/supabase';
import logger from '../utils/logger';

// CIRCLE-807-810: Fallback tiers used if the packages table is empty or RPC fails.
// NOTE: Commercial pricing is NOT shown from the DB — placeholder values only.
const FALLBACK_TIERS = [
  {
    name: 'Starter',
    price: 'Free',
    priceDetail: 'forever',
    description: 'Perfect for getting started',
    features: [
      'Alumni directory access',
      'Event registrations',
      'Basic job board',
      'Group participation',
      'Email notifications',
    ],
    cta: 'Get Started',
    ctaLink: '/register',
    highlighted: false,
  },
  {
    name: 'Alumni Plus',
    price: '$9',
    priceDetail: '/month',
    description: 'For active alumni professionals',
    features: [
      'Everything in Starter',
      'Mentorship program access',
      'Priority job alerts',
      'Advanced directory filters',
      'Profile analytics',
      'Direct messaging',
    ],
    cta: 'Upgrade Now',
    ctaLink: '/plan-upgrade?plan=plus',
    highlighted: true,
  },
  {
    name: 'Enterprise',
    price: 'Custom',
    priceDetail: 'contact us',
    description: 'For institutions and large chapters',
    features: [
      'Everything in Plus',
      'Custom branding (custom domain — coming soon)',
      'Admin analytics dashboard',
      'Bulk user imports',
      'Priority email + phone support',
      'SSO support (requires Supabase Enterprise plan — coming soon)',
    ],
    cta: 'Contact Sales',
    ctaLink: '/contact',
    highlighted: false,
  },
];

export default function PricingPage() {
  const { getUserRole } = useAuth();
  const [tiers, setTiers] = useState(FALLBACK_TIERS);
  const [loading, setLoading] = useState(true);

  // CIRCLE-808: Fetch packages from API (catalog only, not commercial pricing)
  useEffect(() => {
    let cancelled = false;
    async function loadPackages() {
      try {
        const { data, error } = await supabase
          .from('packages')
          .select('id, name, description, tier, is_active')
          .eq('is_active', true)
          .order('display_order', { ascending: true, nullsFirst: false });
        if (cancelled) return;
        if (error) throw error;

        // CIRCLE-809: Fetch feature list per package from package_features
        const packageIds = (data || []).map((p) => p.id);
        let featureMap = {};
        if (packageIds.length > 0) {
          const { data: features } = await supabase
            .from('package_features')
            .select('package_id, feature_key, feature_label')
            .in('package_id', packageIds);
          if (features) {
            features.forEach((f) => {
              if (!featureMap[f.package_id]) featureMap[f.package_id] = [];
              featureMap[f.package_id].push(f.feature_label || f.feature_key);
            });
          }
        }

        if (data && data.length > 0) {
          const mapped = data.map((pkg, idx) => ({
            name: pkg.name,
            // CIRCLE-810: Do NOT show commercial pricing — placeholder values only
            price: 'Custom',
            priceDetail: 'contact us',
            description: pkg.description || '',
            features: featureMap[pkg.id] || [],
            cta: 'Contact Sales',
            ctaLink: '/contact',
            highlighted: idx === 1, // highlight the middle tier
          }));
          setTiers(mapped);
        }
      } catch (err) {
        logger.warn('PricingPage: Falling back to static tiers:', err);
        // Keep FALLBACK_TIERS
      } finally {
        if (!cancelled) setLoading(false);
      }
    }
    loadPackages();
    return () => {
      cancelled = true;
    };
  }, []);

  if (isAdminLike(getUserRole?.())) {
    return <Navigate to="/dashboard" replace />;
  }
  return (
    <div className="max-w-6xl mx-auto">
      <Breadcrumbs items={[{ label: 'Pricing' }]} />

      <div className="text-center mb-12">
        <h1 className="text-3xl font-bold text-gray-900 mb-3">Simple, transparent pricing</h1>
        <p className="text-gray-600 max-w-xl mx-auto">Choose the plan that fits your needs. Upgrade or downgrade anytime.</p>
      </div>

      <div className="grid md:grid-cols-3 gap-6">
        {tiers.map((tier) => (
          <div
            key={tier.name}
            className={cn(
              'rounded-xl border p-6 flex flex-col',
              tier.highlighted
                ? 'border-ocean-500 bg-ocean-50/30 shadow-lg scale-105 md:scale-110 z-10'
                : 'border-gray-200 bg-white'
            )}
          >
            {tier.highlighted && (
              <div className="flex items-center gap-1 text-ocean-700 text-xs font-semibold uppercase tracking-wide mb-3">
                <Star className="w-3 h-3 fill-current" />
                Most Popular
              </div>
            )}
            <h3 className="text-lg font-semibold text-gray-900">{tier.name}</h3>
            <div className="mt-2 flex items-baseline gap-1">
              <span className="text-3xl font-bold text-gray-900">{tier.price}</span>
              <span className="text-sm text-gray-500">{tier.priceDetail}</span>
            </div>
            <p className="text-sm text-gray-600 mt-2 mb-4">{tier.description}</p>
            <ul className="space-y-2 mb-6 flex-1">
              {tier.features.map((feature) => (
                <li key={feature} className="flex items-start gap-2 text-sm text-gray-700">
                  <Check className="w-4 h-4 text-green-600 flex-shrink-0 mt-0.5" />
                  {feature}
                </li>
              ))}
            </ul>
            <Link
              to={tier.ctaLink}
              className={cn(
                'inline-flex items-center justify-center gap-2 px-4 py-2 rounded-lg text-sm font-medium transition-colors',
                tier.highlighted
                  ? 'bg-ocean-600 text-white hover:bg-ocean-700'
                  : 'border border-gray-300 text-gray-700 hover:bg-gray-50'
              )}
            >
              {tier.cta}
              <ArrowRight className="w-4 h-4" />
            </Link>
          </div>
        ))}
      </div>

      <div className="mt-12 text-center text-sm text-gray-500">
        All plans include SSL security and automated database backups. Support is via email and phone during pilot stage.
        Need help choosing? <Link to="/contact" className="text-ocean-600 hover:underline">Contact us</Link>.
      </div>
    </div>
  );
}
