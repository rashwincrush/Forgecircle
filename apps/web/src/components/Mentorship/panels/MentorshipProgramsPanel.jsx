import React, { useState } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { useAuth } from '../../../contexts/AuthContext';
import { supabase } from '../../../utils/supabase';
import { toast } from 'react-hot-toast';
import { RelationshipCardSkeleton } from '../MentorshipSkeleton';
import { EmptyState } from '../../shared/ListStates';

/**
 * Panel showing mentorship programs — structured programs with start/end dates.
 * Reads from the `mentorship_programs` table.
 * Admins and mentors can create; everyone can browse active programs.
 */
export default function MentorshipProgramsPanel() {
  const { user, profile } = useAuth();
  const queryClient = useQueryClient();
  const [showForm, setShowForm] = useState(false);
  const [formData, setFormData] = useState({
    title: '',
    description: '',
    start_date: '',
    end_date: '',
    is_active: true,
  });

  const canCreate = profile?.role === 'admin' || profile?.role === 'super_admin' || profile?.is_mentor;

  // Fetch all programs
  const { data: programs, isLoading, error } = useQuery({
    queryKey: ['mentorship-programs'],
    queryFn: async () => {
      const { data, error } = await supabase
        .from('mentorship_programs')
        .select('id, name, description, status, start_date, end_date, created_at')
        .order('created_at', { ascending: false });
      if (error) throw error;
      return data || [];
    },
    staleTime: 60 * 1000,
  });

  // Create program mutation
  const createProgram = useMutation({
    mutationFn: async (programData) => {
      const { data, error } = await supabase
        .from('mentorship_programs')
        .insert({
          ...programData,
          created_by: user.id,
        })
        .select()
        .single();
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Program created successfully!');
      setShowForm(false);
      setFormData({ title: '', description: '', start_date: '', end_date: '', is_active: true });
      queryClient.invalidateQueries({ queryKey: ['mentorship-programs'] });
    },
    onError: (err) => toast.error('Failed to create program: ' + err.message),
  });

  // Toggle active status
  const toggleActive = useMutation({
    mutationFn: async ({ program, newValue }) => {
      const { error } = await supabase
        .from('mentorship_programs')
        .update({ is_active: newValue, updated_at: new Date().toISOString() })
        .eq('id', program.id);
      if (error) throw error;
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['mentorship-programs'] });
    },
    onError: (err) => toast.error('Failed to update: ' + err.message),
  });

  const handleInputChange = (e) => {
    const { name, value, type, checked } = e.target;
    setFormData((prev) => ({ ...prev, [name]: type === 'checkbox' ? checked : value }));
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    if (!formData.title.trim()) {
      toast.error('Title is required');
      return;
    }
    createProgram.mutate(formData);
  };

  if (isLoading) {
    return (
      <div className="space-y-4">
        {[1, 2, 3].map((i) => <RelationshipCardSkeleton key={i} />)}
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <div className="flex items-start justify-between">
        <div>
          <h2 className="text-xl font-semibold text-gray-900">Mentorship Programs</h2>
          <p className="mt-1 text-sm text-gray-600">
            Structured mentorship programs with defined timelines.
          </p>
        </div>
        {canCreate && (
          <button
            onClick={() => setShowForm(!showForm)}
            className="rounded-md bg-blue-600 px-4 py-2 text-sm font-semibold text-white hover:bg-blue-700"
          >
            {showForm ? 'Cancel' : 'Create Program'}
          </button>
        )}
      </div>

      {/* Create form */}
      {showForm && canCreate && (
        <form onSubmit={handleSubmit} className="rounded-lg border border-gray-200 bg-white p-4 space-y-3">
          <div>
            <label className="block text-sm font-medium text-gray-700">Title</label>
            <input
              type="text"
              name="title"
              value={formData.title}
              onChange={handleInputChange}
              className="mt-1 w-full rounded-md border border-gray-300 px-3 py-2 text-sm focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
              required
            />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700">Description</label>
            <textarea
              name="description"
              value={formData.description}
              onChange={handleInputChange}
              rows={3}
              className="mt-1 w-full rounded-md border border-gray-300 px-3 py-2 text-sm focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
            />
          </div>
          <div className="grid gap-3 sm:grid-cols-2">
            <div>
              <label className="block text-sm font-medium text-gray-700">Start Date</label>
              <input
                type="date"
                name="start_date"
                value={formData.start_date}
                onChange={handleInputChange}
                className="mt-1 w-full rounded-md border border-gray-300 px-3 py-2 text-sm focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700">End Date</label>
              <input
                type="date"
                name="end_date"
                value={formData.end_date}
                onChange={handleInputChange}
                className="mt-1 w-full rounded-md border border-gray-300 px-3 py-2 text-sm focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
              />
            </div>
          </div>
          <label className="flex items-center gap-2 text-sm">
            <input
              type="checkbox"
              name="is_active"
              checked={formData.is_active}
              onChange={handleInputChange}
              className="rounded border-gray-300"
            />
            Active (visible to users)
          </label>
          <button
            type="submit"
            disabled={createProgram.isPending}
            className="rounded-md bg-green-600 px-4 py-2 text-sm font-semibold text-white hover:bg-green-700 disabled:opacity-50"
          >
            {createProgram.isPending ? 'Creating...' : 'Create Program'}
          </button>
        </form>
      )}

      {/* Programs list */}
      {error ? (
        <div className="rounded-lg border border-red-200 bg-red-50 p-4 text-sm text-red-700">
          Error loading programs: {error.message}
        </div>
      ) : !programs || programs.length === 0 ? (
        <EmptyState
          title="No programs yet"
          description={canCreate ? 'Create the first mentorship program for your institution.' : 'Check back later for mentorship programs.'}
        />
      ) : (
        <div className="grid gap-3 sm:grid-cols-2">
          {programs.map((program) => (
            <div key={program.id} className="rounded-lg border border-gray-200 bg-white p-4">
              <div className="flex items-start justify-between">
                <div className="flex-1">
                  <div className="flex items-center gap-2">
                    <span className={`inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium ${program.is_active ? 'bg-green-100 text-green-800' : 'bg-gray-100 text-gray-600'}`}>
                      {program.is_active ? 'Active' : 'Inactive'}
                    </span>
                    {program.start_date && program.end_date && (
                      <span className="text-xs text-gray-500">
                        {new Date(program.start_date).toLocaleDateString()} – {new Date(program.end_date).toLocaleDateString()}
                      </span>
                    )}
                  </div>
                  <h3 className="mt-2 text-sm font-semibold text-gray-900">{program.title}</h3>
                  {program.description && (
                    <p className="mt-1 text-sm text-gray-600 line-clamp-2">{program.description}</p>
                  )}
                </div>
                {canCreate && (
                  <button
                    onClick={() => toggleActive.mutate({ program, newValue: !program.is_active })}
                    className="ml-2 rounded-md bg-gray-50 px-2 py-1 text-xs font-medium text-gray-700 hover:bg-gray-100"
                  >
                    {program.is_active ? 'Deactivate' : 'Activate'}
                  </button>
                )}
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
