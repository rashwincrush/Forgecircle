// Payment Foundation Hooks — Event Payments
// Branch: feature/payment-foundation-manual-mock

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '../utils/supabase';
import { useAuth } from '../contexts/AuthContext';
import {
  getEventPaymentInfo,
  submitEventPayment,
  getMyEventPaymentRecords,
  getEventPaymentsForAdmin,
  verifyEventPayment,
  confirmEventPayment,
  getEventPaymentSettings,
} from '../api/payments';

/**
 * Dev bypass: when window.ALUMNI_AUTH.devBypass is true (Vite dev mode only),
 * return all flags enabled so sidebar + feature-gated UI renders without Supabase.
 * This is a runtime check — it requires explicit dev bypass activation and
 * never triggers in production builds.
 */
const DEV_BYPASS_FLAGS = {
  directory_enabled: true,
  jobs_enabled: true,
  placements_enabled: true,
  mentorship_enabled: true,
  events_enabled: true,
  groups_enabled: true,
  alumni_giving_enabled: true,
  admin_console_enabled: true,
  content_reports_enabled: true,
  support_assistant_enabled: true,
  career_fit_enabled: true,
  mentor_match_ai_enabled: true,
  generate_alert_suggestions_enabled: true,
};

export function useEventPaymentInfo(eventId) {
  return useQuery({
    queryKey: ['eventPaymentInfo', eventId],
    queryFn: async () => {
      const data = await getEventPaymentInfo(eventId);
      return data || null;
    },
    enabled: !!eventId,
    retry: false,
  });
}

export function useMyEventPaymentRecord(eventId) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['myEventPaymentRecord', eventId, user?.id],
    queryFn: async () => {
      if (!user?.id || !eventId) return null;
      const records = await getMyEventPaymentRecords(eventId, user.id);
      return records?.[0] || null;
    },
    enabled: !!(eventId && user?.id),
    retry: false,
  });
}

export function useEventPaymentSettings(eventId) {
  return useQuery({
    queryKey: ['eventPaymentSettings', eventId],
    queryFn: async () => {
      const data = await getEventPaymentSettings(eventId);
      return data || null;
    },
    enabled: !!eventId,
    retry: false,
  });
}

export function useEventPaymentsForAdmin(eventId) {
  return useQuery({
    queryKey: ['eventPaymentsForAdmin', eventId],
    queryFn: async () => {
      const data = await getEventPaymentsForAdmin(eventId);
      return data || [];
    },
    enabled: !!eventId,
  });
}

export function useSubmitEventPayment() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: submitEventPayment,
    onSuccess: (_data, variables) => {
      queryClient.invalidateQueries({ queryKey: ['myEventPaymentRecord', variables.eventId] });
      queryClient.invalidateQueries({ queryKey: ['eventPaymentsForAdmin', variables.eventId] });
    },
  });
}

export function useVerifyEventPayment() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: verifyEventPayment,
    onSuccess: (data) => {
      if (data?.event_id) {
        queryClient.invalidateQueries({ queryKey: ['eventPaymentsForAdmin', data.event_id] });
        queryClient.invalidateQueries({ queryKey: ['myEventPaymentRecord', data.event_id] });
      }
    },
  });
}

export function useMyEventPayments(userId, eventIds) {
  return useQuery({
    queryKey: ['myEventPayments', userId, eventIds],
    queryFn: async () => {
      if (!userId || !eventIds || eventIds.length === 0) return [];
      const { data, error } = await supabase
        .from('event_payment_records')
        .select('*')
        .eq('user_id', userId)
        .in('event_id', eventIds)
        .order('created_at', { ascending: false });
      if (error) throw error;
      return data || [];
    },
    enabled: !!(userId && eventIds && eventIds.length > 0),
  });
}

export function useConfirmEventPayment() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: confirmEventPayment,
    onSuccess: (data) => {
      if (data?.event_id) {
        queryClient.invalidateQueries({ queryKey: ['eventPaymentsForAdmin', data.event_id] });
        queryClient.invalidateQueries({ queryKey: ['myEventPaymentRecord', data.event_id] });
      }
    },
  });
}

export function useFeatureFlags() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['featureFlags', user?.id],
    queryFn: async () => {
      // Dev bypass: return all flags enabled so sidebar + feature-gated UI renders
      if (typeof window !== 'undefined' && window.ALUMNI_AUTH?.devBypass) {
        return DEV_BYPASS_FLAGS;
      }
      const { data, error } = await supabase.rpc('get_feature_flags');
      // Silently return empty flags on auth errors so the gate can fail-closed
      // without crashing the page. Query-key scoping by user.id prevents stale
      // anon results from being reused after login.
      if (error) {
        const status = String(error?.status ?? '');
        const code = String(error?.code ?? '').toLowerCase();
        if (status === '401' || code === '42501' || /permission denied|not authenticated|jwt/i.test(code)) {
          return {};
        }
        throw error;
      }
      const map = {};
      if (data && typeof data === 'object') {
        if (Array.isArray(data)) {
          data.forEach((row) => { map[row.key] = row.enabled; });
        } else {
          Object.entries(data).forEach(([key, value]) => { map[key] = value === true; });
        }
      }
      return map;
    },
    enabled: !!user?.id,
    staleTime: 1000 * 60 * 2, // 2 minutes
  });
}

/**
 * Entitled features hook (Phase 3 — Package & Entitlement System).
 *
 * Calls the get_entitled_features() RPC which merges:
 *   1. Package features from the tenant's active entitlements
 *   2. Tenant-specific feature flag overrides
 *
 * Returns a JSONB map: { feature_key: boolean }.
 * Fail-closed: returns {} on error (caller falls back to global flags).
 *
 * Resolution order in useFeatureFlag:
 *   1. entitledFeatures[flag] === true  → enabled (entitlement wins)
 *   2. entitledFeatures[flag] === false → disabled (entitlement wins)
 *   3. flag not in entitledFeatures     → fall back to global featureFlags
 *   4. flag in neither                  → false (fail-closed)
 */
export function useEntitledFeatures() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['entitledFeatures', user?.id],
    queryFn: async () => {
      // Dev bypass: return all features enabled so sidebar + feature-gated UI renders
      if (typeof window !== 'undefined' && window.ALUMNI_AUTH?.devBypass) {
        return DEV_BYPASS_FLAGS;
      }
      const { data, error } = await supabase.rpc('get_entitled_features');
      if (error) {
        const status = String(error?.status ?? '');
        const code = String(error?.code ?? '').toLowerCase();
        if (status === '401' || code === '42501' || /permission denied|not authenticated|jwt/i.test(code)) {
          return {};
        }
        throw error;
      }
      // RPC returns { entitled_features: { ... } } or just { ... }
      if (data && typeof data === 'object') {
        return data.entitled_features || data;
      }
      return {};
    },
    enabled: !!user?.id,
    staleTime: 1000 * 60 * 2, // 2 minutes
  });
}

/**
 * Human-readable payment status labels.
 */
export const paymentStatusLabels = {
  not_required: 'Not Required',
  pending_payment: 'Payment Pending',
  payment_submitted: 'Awaiting Admin Verification',
  admin_verified: 'Payment Verified; Confirmation Pending',
  confirmed: 'Registration Confirmed',
  failed: 'Payment Rejected',
  cancelled: 'Cancelled',
  refunded: 'Refunded',
};

/**
 * Status badge color mapping.
 */
export const paymentStatusColors = {
  not_required: 'bg-[var(--fc-surface-soft)] text-[var(--fc-text-body)]',
  pending_payment: 'bg-[var(--fc-accent-soft)] text-[var(--fc-accent-text)]',
  payment_submitted: 'bg-[var(--fc-primary-soft)] text-[var(--fc-primary-text)]',
  admin_verified: 'bg-[var(--fc-success-soft)] text-[var(--fc-success-text)]',
  confirmed: 'bg-[var(--fc-success-soft)] text-[var(--fc-success-text)]',
  failed: 'bg-[var(--fc-error-soft)] text-[var(--fc-error-text)]',
  cancelled: 'bg-[var(--fc-surface-soft)] text-[var(--fc-text-muted)]',
  refunded: 'bg-[var(--fc-accent-soft)] text-[var(--fc-accent-text)]',
};
