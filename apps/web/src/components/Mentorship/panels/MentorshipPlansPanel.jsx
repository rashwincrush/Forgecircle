import React, { useState } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { useAuth } from '../../../contexts/AuthContext';
import { supabase } from '../../../utils/supabase';
import { toast } from 'react-hot-toast';
import { RelationshipCardSkeleton } from '../MentorshipSkeleton';
import { EmptyState } from '../../shared/ListStates';

/**
 * Panel showing structured mentorship plans for the current user's relationships.
 * Reads from the `mentorship_plans` table.
 * Plans have status: pending_acceptance | active | completed | declined
 */
export default function MentorshipPlansPanel() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  const [selectedRel, setSelectedRel] = useState(null);
  const [planDraft, setPlanDraft] = useState('');

  // Fetch active relationships for the user (as mentee or mentor)
  const { data: relationships, isLoading: relLoading } = useQuery({
    queryKey: ['plan-relationships', user?.id],
    queryFn: async () => {
      if (!user?.id) return [];
      const { data, error } = await supabase
        .from('v_my_mentorship_relationships')
        .select('id, mentor_id, mentee_id, mentor_name, mentee_name, status')
        .or(`mentor_id.eq.${user.id},mentee_id.eq.${user.id}`)
        .eq('status', 'active')
        .order('start_date', { ascending: false });
      if (error) throw error;
      return data || [];
    },
    enabled: !!user?.id,
    staleTime: 30 * 1000,
  });

  // Fetch plans for the selected relationship (or all if none selected)
  const { data: plans, isLoading: plansLoading, error } = useQuery({
    queryKey: ['mentorship-plans', selectedRel?.id || 'all', user?.id],
    queryFn: async () => {
      if (!user?.id) return [];
      let query = supabase
        .from('mentorship_plans')
        .select('id, mentor_id, mentee_id, relationship_id, title, description, status, created_at, updated_at')
        .or(`mentor_id.eq.${user.id},mentee_id.eq.${user.id}`)
        .order('created_at', { ascending: false });
      if (selectedRel) {
        query = query.eq('mentor_id', selectedRel.mentor_id).eq('mentee_id', selectedRel.mentee_id);
      }
      const { data, error } = await query;
      if (error) throw error;
      return data || [];
    },
    enabled: !!user?.id,
    staleTime: 30 * 1000,
  });

  // Create plan mutation
  const createPlan = useMutation({
    mutationFn: async ({ rel, planText }) => {
      const { data, error } = await supabase
        .from('mentorship_plans')
        .insert({
          mentor_id: rel.mentor_id,
          mentee_id: rel.mentee_id,
          plan: { description: planText, milestones: [] },
          status: 'pending_acceptance',
          created_by: user.id,
        })
        .select()
        .single();
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Plan created — pending mentee acceptance.');
      setPlanDraft('');
      queryClient.invalidateQueries({ queryKey: ['mentorship-plans'] });
    },
    onError: (err) => toast.error('Failed to create plan: ' + err.message),
  });

  // Update plan status mutation
  const updatePlanStatus = useMutation({
    mutationFn: async ({ planId, status }) => {
      const { data, error } = await supabase
        .from('mentorship_plans')
        .update({ status, updated_at: new Date().toISOString() })
        .eq('id', planId)
        .select()
        .single();
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Plan status updated.');
      queryClient.invalidateQueries({ queryKey: ['mentorship-plans'] });
    },
    onError: (err) => toast.error('Failed to update plan: ' + err.message),
  });

  const statusBadge = (status) => {
    const styles = {
      pending_acceptance: 'bg-yellow-100 text-yellow-800',
      active: 'bg-green-100 text-green-800',
      completed: 'bg-blue-100 text-blue-800',
      declined: 'bg-red-100 text-red-800',
    };
    return (
      <span className={`inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium ${styles[status] || 'bg-gray-100 text-gray-800'}`}>
        {status?.replace(/_/g, ' ')}
      </span>
    );
  };

  if (relLoading) {
    return (
      <div className="space-y-4">
        {[1, 2, 3].map((i) => <RelationshipCardSkeleton key={i} />)}
      </div>
    );
  }

  if (!relationships || relationships.length === 0) {
    return (
      <EmptyState
        title="No active mentorships"
        description="You need an active mentorship relationship to create plans."
        actionLabel="Find mentors"
        onAction={() => window.history.pushState({}, '', '/mentorship?tab=discover')}
      />
    );
  }

  return (
    <div className="space-y-6">
      <div>
        <h2 className="text-xl font-semibold text-gray-900">Mentorship Plans</h2>
        <p className="mt-1 text-sm text-gray-600">
          Create structured plans with milestones for each mentorship relationship.
        </p>
      </div>

      {/* Relationship selector */}
      <div className="flex flex-wrap gap-2">
        <button
          onClick={() => setSelectedRel(null)}
          className={`rounded-full px-3 py-1.5 text-sm font-medium ${!selectedRel ? 'bg-blue-600 text-white' : 'bg-gray-100 text-gray-600 hover:bg-gray-200'}`}
        >
          All relationships
        </button>
        {relationships.map((rel) => {
          const name = rel.mentor_id === user.id ? rel.mentee_name : rel.mentor_name;
          return (
            <button
              key={rel.id}
              onClick={() => setSelectedRel(rel)}
              className={`rounded-full px-3 py-1.5 text-sm font-medium ${selectedRel?.id === rel.id ? 'bg-blue-600 text-white' : 'bg-gray-100 text-gray-600 hover:bg-gray-200'}`}
            >
              {name || 'Relationship'}
            </button>
          );
        })}
      </div>

      {/* Create plan form */}
      {selectedRel && (
        <div className="rounded-lg border border-gray-200 bg-white p-4">
          <h3 className="text-sm font-semibold text-gray-900 mb-2">Create New Plan</h3>
          <textarea
            value={planDraft}
            onChange={(e) => setPlanDraft(e.target.value)}
            placeholder="Describe the mentorship plan, goals, and milestones..."
            className="w-full rounded-md border border-gray-300 px-3 py-2 text-sm focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
            rows={3}
          />
          <button
            onClick={() => createPlan.mutate({ rel: selectedRel, planText: planDraft })}
            disabled={!planDraft.trim() || createPlan.isPending}
            className="mt-2 rounded-md bg-blue-600 px-4 py-2 text-sm font-semibold text-white hover:bg-blue-700 disabled:opacity-50"
          >
            {createPlan.isPending ? 'Creating...' : 'Create Plan'}
          </button>
        </div>
      )}

      {/* Plans list */}
      {plansLoading ? (
        <div className="space-y-3">
          {[1, 2].map((i) => <div key={i} className="h-24 animate-pulse rounded-lg bg-gray-100" />)}
        </div>
      ) : error ? (
        <div className="rounded-lg border border-red-200 bg-red-50 p-4 text-sm text-red-700">
          Error loading plans: {error.message}
        </div>
      ) : !plans || plans.length === 0 ? (
        <EmptyState
          title="No plans yet"
          description="Select a relationship and create your first mentorship plan."
        />
      ) : (
        <div className="space-y-3">
          {plans.map((plan) => (
            <div key={plan.id} className="rounded-lg border border-gray-200 bg-white p-4">
              <div className="flex items-start justify-between">
                <div className="flex-1">
                  <div className="flex items-center gap-2">
                    {statusBadge(plan.status)}
                    <span className="text-xs text-gray-500">
                      {new Date(plan.created_at).toLocaleDateString()}
                    </span>
                  </div>
                  <p className="mt-2 text-sm text-gray-700">
                    {plan.plan?.description || JSON.stringify(plan.plan)}
                  </p>
                  {plan.plan?.milestones?.length > 0 && (
                    <ul className="mt-3 space-y-1">
                      {plan.plan.milestones.map((m, i) => (
                        <li key={i} className="flex items-center gap-2 text-sm text-gray-600">
                          <span className={`h-2 w-2 rounded-full ${m.completed ? 'bg-green-500' : 'bg-gray-300'}`} />
                          {m.title || m.name || `Milestone ${i + 1}`}
                        </li>
                      ))}
                    </ul>
                  )}
                </div>
                <div className="flex flex-col gap-1">
                  {plan.status === 'pending_acceptance' && plan.mentee_id === user.id && (
                    <>
                      <button
                        onClick={() => updatePlanStatus.mutate({ planId: plan.id, status: 'active' })}
                        className="rounded-md bg-green-600 px-3 py-1 text-xs font-semibold text-white hover:bg-green-700"
                      >
                        Accept
                      </button>
                      <button
                        onClick={() => updatePlanStatus.mutate({ planId: plan.id, status: 'declined' })}
                        className="rounded-md bg-red-600 px-3 py-1 text-xs font-semibold text-white hover:bg-red-700"
                      >
                        Decline
                      </button>
                    </>
                  )}
                  {plan.status === 'active' && (
                    <button
                      onClick={() => updatePlanStatus.mutate({ planId: plan.id, status: 'completed' })}
                      className="rounded-md bg-blue-600 px-3 py-1 text-xs font-semibold text-white hover:bg-blue-700"
                    >
                      Mark Complete
                    </button>
                  )}
                </div>
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
