import React, { useState } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { useAuth } from '../../../contexts/AuthContext';
import { supabase } from '../../../utils/supabase';
import { toast } from 'react-hot-toast';
import { RelationshipCardSkeleton } from '../MentorshipSkeleton';
import { EmptyState } from '../../shared/ListStates';

/**
 * Panel showing mentorship appointments booked from mentor availability slots.
 * Reads from the `mentorship_appointments` table.
 * Mentees can book; mentors can view/cancel.
 */
export default function MentorshipAppointmentsPanel() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  const [showBooking, setShowBooking] = useState(false);
  const [selectedSlot, setSelectedSlot] = useState(null);
  const [topic, setTopic] = useState('');
  const [notes, setNotes] = useState('');

  // Fetch upcoming appointments for the user
  const { data: appointments, isLoading, error } = useQuery({
    queryKey: ['mentorship-appointments', user?.id],
    queryFn: async () => {
      if (!user?.id) return [];
      const { data, error } = await supabase
        .from('mentorship_appointments')
        .select(`
          id,
          availability_id,
          mentee_id,
          topic,
          notes,
          status,
          meeting_url,
          created_at,
          mentor_availability!inner(
            id,
            mentor_id,
            start_time,
            end_time,
            status
          )
        `)
        .or(`mentee_id.eq.${user.id},mentor_availability.mentor_id.eq.${user.id}`)
        .order('created_at', { ascending: false });
      if (error) throw error;
      return data || [];
    },
    enabled: !!user?.id,
    staleTime: 30 * 1000,
  });

  // Fetch available slots (mentor availability that is open)
  const { data: availableSlots, isLoading: slotsLoading } = useQuery({
    queryKey: ['mentor-availability-open', user?.id],
    queryFn: async () => {
      if (!user?.id) return [];
      // Get availability slots from mentors that the user has an active relationship with
      const { data: rels, error: relError } = await supabase
        .from('mentorship_relationships')
        .select('mentor_id')
        .eq('mentee_id', user.id)
        .eq('status', 'active');
      if (relError) throw relError;
      const mentorIds = (rels || []).map((r) => r.mentor_id);
      if (mentorIds.length === 0) return [];

      const now = new Date();
      const today = now.toISOString().slice(0, 10);
      const currentTime = now.toISOString().slice(11, 19);

      const { data, error } = await supabase
        .from('mentor_availability')
        .select('id, mentor_id, date, start_time, end_time, status, notes')
        .in('mentor_id', mentorIds)
        .eq('status', 'open')
        .gte('date', today)
        .order('date', { ascending: true })
        .order('start_time', { ascending: true });
      if (error) throw error;

      return (data || []).filter((slot) => {
        if (slot.date > today) return true;
        if (slot.date === today && slot.start_time > currentTime) return true;
        return false;
      });
    },
    enabled: !!user?.id && showBooking,
    staleTime: 30 * 1000,
  });

  // Book appointment mutation
  const bookAppointment = useMutation({
    mutationFn: async ({ slot, topicText, notesText }) => {
      const { data, error } = await supabase
        .from('mentorship_appointments')
        .insert({
          availability_id: slot.id,
          mentee_id: user.id,
          topic: topicText,
          notes: notesText,
          status: 'scheduled',
        })
        .select()
        .single();
      if (error) throw error;

      // Mark the availability slot as booked
      await supabase
        .from('mentor_availability')
        .update({ status: 'booked' })
        .eq('id', slot.id);

      return data;
    },
    onSuccess: () => {
      toast.success('Appointment booked successfully!');
      setShowBooking(false);
      setTopic('');
      setNotes('');
      setSelectedSlot(null);
      queryClient.invalidateQueries({ queryKey: ['mentorship-appointments'] });
      queryClient.invalidateQueries({ queryKey: ['mentor-availability-open'] });
    },
    onError: (err) => toast.error('Failed to book appointment: ' + err.message),
  });

  // Cancel appointment mutation
  const cancelAppointment = useMutation({
    mutationFn: async ({ appointment }) => {
      const { error } = await supabase
        .from('mentorship_appointments')
        .update({ status: 'cancelled', updated_at: new Date().toISOString() })
        .eq('id', appointment.id);
      if (error) throw error;

      // Free the availability slot
      if (appointment.availability_id) {
        await supabase
          .from('mentor_availability')
          .update({ status: 'open' })
          .eq('id', appointment.availability_id);
      }
    },
    onSuccess: () => {
      toast.success('Appointment cancelled.');
      queryClient.invalidateQueries({ queryKey: ['mentorship-appointments'] });
      queryClient.invalidateQueries({ queryKey: ['mentor-availability-open'] });
    },
    onError: (err) => toast.error('Failed to cancel: ' + err.message),
  });

  const statusBadge = (status) => {
    const styles = {
      scheduled: 'bg-blue-100 text-blue-800',
      completed: 'bg-green-100 text-green-800',
      cancelled: 'bg-red-100 text-red-800',
      no_show: 'bg-yellow-100 text-yellow-800',
    };
    return (
      <span className={`inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium ${styles[status] || 'bg-gray-100 text-gray-800'}`}>
        {status?.replace(/_/g, ' ')}
      </span>
    );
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
          <h2 className="text-xl font-semibold text-gray-900">Appointments</h2>
          <p className="mt-1 text-sm text-gray-600">
            Book and manage mentorship session appointments.
          </p>
        </div>
        <button
          onClick={() => setShowBooking(!showBooking)}
          className="rounded-md bg-blue-600 px-4 py-2 text-sm font-semibold text-white hover:bg-blue-700"
        >
          {showBooking ? 'Cancel' : 'Book Appointment'}
        </button>
      </div>

      {/* Booking form */}
      {showBooking && (
        <div className="rounded-lg border border-gray-200 bg-white p-4">
          <h3 className="text-sm font-semibold text-gray-900 mb-3">Select an Available Slot</h3>
          {slotsLoading ? (
            <div className="space-y-2">
              {[1, 2, 3].map((i) => <div key={i} className="h-12 animate-pulse rounded bg-gray-100" />)}
            </div>
          ) : !availableSlots || availableSlots.length === 0 ? (
            <p className="text-sm text-gray-500">No available slots from your mentors. Ask your mentor to open availability.</p>
          ) : (
            <div className="space-y-3">
              <div className="grid gap-2 sm:grid-cols-2">
                {availableSlots.map((slot) => {
                  const slotDateTime = new Date(`${slot.date}T${slot.start_time}`);
                  const slotEndTime = new Date(`${slot.date}T${slot.end_time}`);
                  return (
                    <button
                      key={slot.id}
                      onClick={() => setSelectedSlot(slot)}
                      className={`rounded-md border p-3 text-left text-sm ${selectedSlot?.id === slot.id ? 'border-blue-500 bg-blue-50' : 'border-gray-200 hover:border-gray-300'}`}
                    >
                      <div className="font-medium">{slotDateTime.toLocaleDateString()}</div>
                      <div className="text-gray-600">
                        {slotDateTime.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
                        {' – '}
                        {slotEndTime.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
                      </div>
                      {slot.notes && <div className="mt-1 text-xs text-gray-500">{slot.notes}</div>}
                    </button>
                  );
                })}
              </div>

              {selectedSlot && (
                <div className="space-y-2 border-t border-gray-200 pt-3">
                  <input
                    type="text"
                    value={topic}
                    onChange={(e) => setTopic(e.target.value)}
                    placeholder="Topic for this session"
                    className="w-full rounded-md border border-gray-300 px-3 py-2 text-sm focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
                  />
                  <textarea
                    value={notes}
                    onChange={(e) => setNotes(e.target.value)}
                    placeholder="Notes for your mentor (optional)"
                    className="w-full rounded-md border border-gray-300 px-3 py-2 text-sm focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
                    rows={2}
                  />
                  <button
                    onClick={() => bookAppointment.mutate({ slot: selectedSlot, topicText: topic, notesText: notes })}
                    disabled={!topic.trim() || bookAppointment.isPending}
                    className="rounded-md bg-green-600 px-4 py-2 text-sm font-semibold text-white hover:bg-green-700 disabled:opacity-50"
                  >
                    {bookAppointment.isPending ? 'Booking...' : 'Confirm Booking'}
                  </button>
                </div>
              )}
            </div>
          )}
        </div>
      )}

      {/* Appointments list */}
      {error ? (
        <div className="rounded-lg border border-red-200 bg-red-50 p-4 text-sm text-red-700">
          Error loading appointments: {error.message}
        </div>
      ) : !appointments || appointments.length === 0 ? (
        <EmptyState
          title="No appointments"
          description="Book your first mentorship appointment using the button above."
        />
      ) : (
        <div className="space-y-3">
          {appointments.map((apt) => {
            const slot = apt.mentor_availability;
            const isMentor = slot?.mentor_id === user.id;
            return (
              <div key={apt.id} className="rounded-lg border border-gray-200 bg-white p-4">
                <div className="flex items-start justify-between">
                  <div className="flex-1">
                    <div className="flex items-center gap-2">
                      {statusBadge(apt.status)}
                      <span className="text-xs text-gray-500">
                        {slot ? new Date(slot.start_time).toLocaleString() : 'Time TBD'}
                      </span>
                      <span className="text-xs text-gray-400">
                        {isMentor ? '(as mentor)' : '(as mentee)'}
                      </span>
                    </div>
                    <h4 className="mt-2 text-sm font-semibold text-gray-900">{apt.topic || 'No topic'}</h4>
                    {apt.notes && <p className="mt-1 text-sm text-gray-600">{apt.notes}</p>}
                    {apt.meeting_url && apt.status === 'scheduled' && (
                      <a
                        href={apt.meeting_url}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="mt-2 inline-block text-sm font-medium text-blue-600 hover:text-blue-700"
                      >
                        Join meeting →
                      </a>
                    )}
                  </div>
                  {apt.status === 'scheduled' && (
                    <button
                      onClick={() => cancelAppointment.mutate({ appointment: apt })}
                      className="rounded-md bg-red-50 px-3 py-1 text-xs font-semibold text-red-700 hover:bg-red-100"
                    >
                      Cancel
                    </button>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}
