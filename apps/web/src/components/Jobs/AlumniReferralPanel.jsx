/**
 * AlumniReferralPanel — Alumni referral UI for the Jobs module (TS-JOB-11)
 *
 * Renders on job detail pages for alumni users. Provides:
 *  - "Refer a Job Lead" button that opens a referral form
 *  - Form to share a job lead with one or more students (by email)
 *  - List of referrals made by the current alumni user for this job
 *  - Referral status badges (pending, applied, offered, hired, etc.)
 *
 * Uses the alumni_referrals table via Supabase.
 * ForgeRouter V4
 */

import React, { useState, useEffect, useCallback } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { createAlumniReferral, getReferralsForJob } from '../../api/jobs';
import { Send, Users, X, Mail, TrendingUp, Loader2 } from 'lucide-react';
import toast from 'react-hot-toast';

const OUTCOME_BADGE = {
  pending: 'bg-gray-100 text-gray-800',
  applied: 'bg-blue-100 text-blue-800',
  shortlisted: 'bg-indigo-100 text-indigo-800',
  offered: 'bg-purple-100 text-purple-800',
  hired: 'bg-green-100 text-green-800',
  rejected: 'bg-red-100 text-red-800',
  withdrawn: 'bg-gray-100 text-gray-500',
};

function StatusBadge({ status }) {
  const cls = OUTCOME_BADGE[status] || 'bg-gray-100 text-gray-800';
  return (
    <span className={`px-2 py-1 rounded-full text-xs font-medium capitalize ${cls}`}>
      {status || 'pending'}
    </span>
  );
}

export default function AlumniReferralPanel({ jobId, jobTitle, companyName }) {
  const { user, getUserRole } = useAuth();
  const userRole = typeof getUserRole === 'function' ? getUserRole() : null;
  const isAlumni = userRole === 'alumni';

  const [showForm, setShowForm] = useState(false);
  const [emails, setEmails] = useState('');
  const [note, setNote] = useState('');
  const [submitting, setSubmitting] = useState(false);
  const [referrals, setReferrals] = useState([]);
  const [loading, setLoading] = useState(true);

  const loadReferrals = useCallback(async () => {
    if (!jobId) return;
    setLoading(true);
    try {
      const { data, error } = await getReferralsForJob(jobId);
      if (error) throw error;
      // Filter to only the current alumni's referrals for this job
      const mine = (data || []).filter((r) => r.shared_by_profile_id === user?.id);
      setReferrals(mine);
    } catch (err) {
      // Silently fail — non-blocking
      setReferrals([]);
    } finally {
      setLoading(false);
    }
  }, [jobId, user?.id]);

  useEffect(() => {
    if (isAlumni && jobId) {
      loadReferrals();
    } else {
      setLoading(false);
    }
  }, [isAlumni, jobId, loadReferrals]);

  const handleSubmit = async (e) => {
    e.preventDefault();
    const emailList = emails
      .split(',')
      .map((em) => em.trim())
      .filter(Boolean);

    if (emailList.length === 0) {
      toast.error('Please enter at least one student email.');
      return;
    }

    // Basic email validation
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    const invalid = emailList.find((em) => !emailRegex.test(em));
    if (invalid) {
      toast.error(`Invalid email: ${invalid}`);
      return;
    }

    setSubmitting(true);
    try {
      const { data, error } = await createAlumniReferral(jobId, emailList, note.trim());
      if (error) throw error;
      const referred = data?.referredCount || 0;
      const skipped = data?.skippedCount || 0;
      if (referred > 0 && skipped > 0) {
        toast.success(`Referral sent to ${referred} student${referred !== 1 ? 's' : ''}. ${skipped} already referred.`);
      } else if (referred > 0) {
        toast.success(`Referral sent to ${referred} student${referred !== 1 ? 's' : ''}.`);
      } else if (skipped > 0) {
        toast.error(`All ${skipped} student${skipped !== 1 ? 's' : ''} already referred to this job.`);
      }
      setShowForm(false);
      setEmails('');
      setNote('');
      loadReferrals();
    } catch (err) {
      toast.error(err.message || 'Failed to send referral.');
    } finally {
      setSubmitting(false);
    }
  };

  // Only render for alumni users
  if (!isAlumni) return null;

  return (
    <div className="bg-white rounded-2xl shadow-sm border p-6" data-testid="alumni-referral-panel">
      <div className="flex items-center justify-between mb-4">
        <div className="flex items-center gap-2">
          <Users className="w-5 h-5 text-ocean-500" />
          <h2 className="text-lg font-semibold text-gray-900">Refer Students</h2>
        </div>
        {!showForm && (
          <button
            type="button"
            onClick={() => setShowForm(true)}
            className="inline-flex items-center gap-2 px-3 py-2 rounded-lg bg-ocean-600 text-white text-sm font-semibold hover:bg-ocean-700 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
          >
            <Send className="w-4 h-4" />
            Refer a Job Lead
          </button>
        )}
      </div>

      {/* Referral Form */}
      {showForm && (
        <form onSubmit={handleSubmit} className="mb-6 bg-ocean-50 border border-ocean-200 rounded-xl p-4 space-y-4">
          <div className="flex items-center justify-between">
            <div>
              <h3 className="text-sm font-semibold text-gray-900">Share this job lead</h3>
              <p className="text-xs text-gray-500 mt-0.5">
                {jobTitle || 'This job'}{companyName ? ` · ${companyName}` : ''}
              </p>
            </div>
            <button
              type="button"
              onClick={() => { setShowForm(false); setEmails(''); setNote(''); }}
              className="text-gray-400 hover:text-gray-600"
              aria-label="Close referral form"
            >
              <X className="w-5 h-5" />
            </button>
          </div>

          <div>
            <label className="block text-xs font-medium text-gray-700 mb-1">
              Student emails (comma-separated)
            </label>
            <div className="relative">
              <Mail className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
              <input
                type="text"
                value={emails}
                onChange={(e) => setEmails(e.target.value)}
                placeholder="student1@example.com, student2@example.com"
                className="w-full border border-gray-300 rounded-lg pl-9 pr-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500"
                autoFocus
              />
            </div>
          </div>

          <div>
            <label className="block text-xs font-medium text-gray-700 mb-1">
              Note (optional)
            </label>
            <textarea
              value={note}
              onChange={(e) => setNote(e.target.value)}
              rows={2}
              placeholder="Add a personal note for the students..."
              className="w-full border border-gray-300 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-ocean-500"
            />
          </div>

          <div className="flex justify-end gap-2">
            <button
              type="button"
              onClick={() => { setShowForm(false); setEmails(''); setNote(''); }}
              className="px-3 py-2 text-sm font-medium text-gray-600 hover:text-gray-800 rounded-lg hover:bg-gray-100 transition-colors"
            >
              Cancel
            </button>
            <button
              type="submit"
              disabled={submitting}
              className="inline-flex items-center gap-2 px-4 py-2 text-sm font-semibold text-white bg-ocean-600 rounded-lg hover:bg-ocean-700 disabled:opacity-50 transition-colors"
            >
              {submitting ? (
                <><Loader2 className="w-4 h-4 animate-spin" /> Sending…</>
              ) : (
                <><Send className="w-4 h-4" /> Send Referral</>
              )}
            </button>
          </div>
        </form>
      )}

      {/* Referrals List */}
      <div>
        <h3 className="text-sm font-semibold text-gray-700 mb-3 flex items-center gap-2">
          <TrendingUp className="w-4 h-4 text-gray-400" />
          My Referrals for this Job
        </h3>

        {loading ? (
          <div className="flex justify-center py-6">
            <Loader2 className="w-5 h-5 text-ocean-500 animate-spin" />
          </div>
        ) : referrals.length === 0 ? (
          <div className="text-center py-8">
            <Users className="w-10 h-10 text-gray-300 mx-auto mb-2" />
            <p className="text-sm text-gray-500">No referrals yet for this job.</p>
            <p className="text-xs text-gray-400 mt-1">Click "Refer a Job Lead" to share with students.</p>
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-gray-200">
              <thead className="bg-gray-50">
                <tr>
                  <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Student</th>
                  <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Email</th>
                  <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Status</th>
                  <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Referred On</th>
                </tr>
              </thead>
              <tbody className="bg-white divide-y divide-gray-200">
                {referrals.map((ref) => (
                  <tr key={ref.id}>
                    <td className="px-4 py-2 text-sm text-gray-900">
                      {ref.applicant?.full_name || '—'}
                    </td>
                    <td className="px-4 py-2 text-sm text-gray-500">
                      {ref.applicant?.email || '—'}
                    </td>
                    <td className="px-4 py-2">
                      <StatusBadge status={ref.outcome_status} />
                    </td>
                    <td className="px-4 py-2 text-sm text-gray-500">
                      {ref.created_at ? new Date(ref.created_at).toLocaleDateString() : '—'}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
}
