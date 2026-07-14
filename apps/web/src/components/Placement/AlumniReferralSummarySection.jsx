/**
 * AlumniReferralSummarySection -- Alumni self-view of shared leads and impact
 * Reuses jobs.shared_by_profile_id + alumni_referrals (Phase 3B)
 * FADOS V4
 */

import React, { useEffect, useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import { fetchMySharedLeadsWithStatus, fetchMyReferralImpact } from '../../api/placementApi';

const STATUS_BADGE = {
  pending: 'bg-yellow-100 text-yellow-800',
  approved: 'bg-green-100 text-green-800',
  rejected: 'bg-red-100 text-red-800',
};

const OUTCOME_BADGE = {
  pending: 'bg-gray-100 text-gray-800',
  applied: 'bg-blue-100 text-blue-800',
  shortlisted: 'bg-indigo-100 text-indigo-800',
  offered: 'bg-purple-100 text-purple-800',
  hired: 'bg-green-100 text-green-800',
  rejected: 'bg-red-100 text-red-800',
  withdrawn: 'bg-gray-100 text-gray-500',
};

export default function AlumniReferralSummarySection() {
  const { user } = useAuth();
  const [leads, setLeads] = useState([]);
  const [impact, setImpact] = useState(null);
  const [loading, setLoading] = useState(true);

  // AL6: Bulk referral state
  const [shareLead, setShareLead] = useState(null); // lead being shared
  const [shareEmails, setShareEmails] = useState('');
  const [sharing, setSharing] = useState(false);
  const [shareMsg, setShareMsg] = useState(null); // { type: 'success' | 'error', text }

  // AL6: Share a job lead with multiple students by email
  const handleBulkShare = async () => {
    setShareMsg(null);
    const emails = shareEmails
      .split(',')
      .map((e) => e.trim())
      .filter(Boolean);
    if (emails.length === 0 || !shareLead) {
      setShareMsg({ type: 'error', text: 'Please enter at least one student email.' });
      return;
    }
    setSharing(true);
    try {
      // Look up student profile IDs by email
      const { data: profiles, error: profileErr } = await supabase
        .from('profiles')
        .select('id')
        .in('email', emails);
      if (profileErr) throw profileErr;
      if (!profiles || profiles.length === 0) {
        setShareMsg({ type: 'error', text: 'No matching student profiles found for those emails.' });
        setSharing(false);
        return;
      }
      // Insert a notification for each matched student
      const jobLink = `${window.location.origin}/jobs/${shareLead.id}`;
      const inserts = profiles.map((p) => ({
        recipient_id: p.id,
        type: 'alumni_referral',
        title: 'New Job Referral',
        message: `An alumni has shared a job lead with you: "${shareLead.title}"${shareLead.company_name ? ` at ${shareLead.company_name}` : ''}. View it here: ${jobLink}`,
        metadata: { entity_type: 'alumni_referral', job_id: shareLead.id, shared_by: user?.id },
      }));
      const { error: notifErr } = await supabase.from('notifications').insert(inserts);
      if (notifErr) throw notifErr;
      setShareMsg({
        type: 'success',
        text: `Shared with ${profiles.length} student${profiles.length === 1 ? '' : 's'} successfully.`,
      });
      setShareEmails('');
    } catch (err) {
      setShareMsg({ type: 'error', text: err.message || 'Failed to share referral.' });
    } finally {
      setSharing(false);
    }
  };

  useEffect(() => {
    const load = async () => {
      if (!user?.id) return;
      setLoading(true);
      const [leadsRes, impactRes] = await Promise.all([
        fetchMySharedLeadsWithStatus(user.id),
        fetchMyReferralImpact(),
      ]);
      if (!leadsRes.error) setLeads(leadsRes.data || []);
      if (!impactRes.error) setImpact(impactRes.data?.[0] || null);
      setLoading(false);
    };
    load();
  }, [user?.id]);

  if (loading) {
    return (
      <div className="bg-white rounded-lg shadow p-6">
        <div className="flex justify-center">
          <div className="animate-spin rounded-full h-6 w-6 border-b-2 border-indigo-500"></div>
        </div>
      </div>
    );
  }

  return (
    <div className="bg-white rounded-lg shadow p-6 space-y-6" data-testid="alumni-referral-summary">
      <h2 className="text-lg font-semibold">My Referrals</h2>

      {/* Impact Stats */}
      {impact && (
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
          {[
            { label: 'Total Referred', value: impact.total_referrals || 0 },
            { label: 'Converted to Application', value: impact.converted_to_application || 0 },
            { label: 'Converted to Offer', value: impact.converted_to_offer || 0 },
            { label: 'Hired', value: impact.hired || 0 },
          ].map((stat) => (
            <div key={stat.label} className="bg-gray-50 rounded-lg p-3 text-center">
              <div className="text-xl font-bold text-indigo-600">{stat.value}</div>
              <div className="text-xs text-gray-500">{stat.label}</div>
            </div>
          ))}
        </div>
      )}

      {/* Shared Leads */}
      <div>
        <h3 className="text-md font-semibold mb-2">Shared Job Leads</h3>
        {leads.length === 0 ? (
          <p className="text-gray-500 text-sm">You have not shared any job leads yet.</p>
        ) : (
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-gray-200">
              <thead className="bg-gray-50">
                <tr>
                  <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Job</th>
                  <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Company</th>
                  <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Status</th>
                  <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Referral Status</th>
                  <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Outcome</th>
                  <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Converted</th>
                  <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Drive</th>
                  <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Share</th>
                </tr>
              </thead>
              <tbody className="bg-white divide-y divide-gray-200">
                {leads.map((lead) => (
                  <tr key={lead.id}>
                    <td className="px-4 py-2 text-sm text-gray-900">{lead.title}</td>
                    <td className="px-4 py-2 text-sm text-gray-500">{lead.company_name || '—'}</td>
                    <td className="px-4 py-2">
                      <span className={`px-2 py-1 rounded-full text-xs font-medium capitalize ${STATUS_BADGE[lead.approval_status] || 'bg-gray-100 text-gray-800'}`}>
                        {lead.approval_status}
                      </span>
                    </td>
                    {/* AL5: Referral status badge (expired/active/outcome) */}
                    <td className="px-4 py-2">
                      {lead.is_expired ? (
                        <span className="px-2 py-1 rounded-full text-xs font-medium bg-red-100 text-red-800">Expired</span>
                      ) : lead.is_active && !lead.is_deleted ? (
                        <span className="px-2 py-1 rounded-full text-xs font-medium bg-green-100 text-green-800">Active</span>
                      ) : lead.outcome_status ? (
                        <span className={`px-2 py-1 rounded-full text-xs font-medium capitalize ${OUTCOME_BADGE[lead.outcome_status] || 'bg-gray-100 text-gray-800'}`}>
                          {lead.outcome_status}
                        </span>
                      ) : (
                        <span className="text-xs text-gray-400">—</span>
                      )}
                    </td>
                    <td className="px-4 py-2">
                      {lead.outcome_status ? (
                        <span className={`px-2 py-1 rounded-full text-xs font-medium capitalize ${OUTCOME_BADGE[lead.outcome_status] || 'bg-gray-100 text-gray-800'}`}>
                          {lead.outcome_status}
                        </span>
                      ) : (
                        <span className="text-xs text-gray-400">—</span>
                      )}
                    </td>
                    {/* AL5: Converted to application date */}
                    <td className="px-4 py-2 text-sm text-gray-500">
                      {lead.converted_to_application_at
                        ? new Date(lead.converted_to_application_at).toLocaleDateString()
                        : '—'}
                    </td>
                    <td className="px-4 py-2 text-sm text-gray-500">
                      {lead.placement_drive_id ? 'Linked' : '—'}
                    </td>
                    {/* AL6: Share with students button */}
                    <td className="px-4 py-2">
                      <button
                        type="button"
                        onClick={() => { setShareLead(lead); setShareEmails(''); setShareMsg(null); }}
                        className="text-xs font-medium text-indigo-600 hover:text-indigo-800"
                      >
                        Share with Students
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>

      {/* AL6: Bulk Share with Students modal */}
      {shareLead && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-40">
          <div className="bg-white rounded-lg shadow-lg p-6 w-full max-w-md space-y-4">
            <div className="flex justify-between items-start">
              <div>
                <h3 className="text-md font-semibold">Share with Students</h3>
                <p className="text-xs text-gray-500 mt-1">
                  {shareLead.title}{shareLead.company_name ? ` · ${shareLead.company_name}` : ''}
                </p>
              </div>
              <button
                type="button"
                onClick={() => setShareLead(null)}
                className="text-gray-400 hover:text-gray-600 text-xl leading-none"
                aria-label="Close"
              >
                &times;
              </button>
            </div>
            <div>
              <label className="block text-xs font-medium text-gray-700 mb-1">Student emails (comma-separated)</label>
              <input
                type="text"
                value={shareEmails}
                onChange={(e) => setShareEmails(e.target.value)}
                placeholder="student1@example.com, student2@example.com"
                className="w-full border border-gray-300 rounded-md px-3 py-2 text-sm focus:outline-none focus:ring-1 focus:ring-indigo-500"
              />
            </div>
            {shareMsg && (
              <p className={`text-xs ${shareMsg.type === 'error' ? 'text-red-600' : 'text-green-600'}`}>
                {shareMsg.text}
              </p>
            )}
            <div className="flex justify-end gap-2">
              <button
                type="button"
                onClick={() => setShareLead(null)}
                className="px-3 py-1.5 text-sm font-medium text-gray-600 hover:text-gray-800"
              >
                Cancel
              </button>
              <button
                type="button"
                onClick={handleBulkShare}
                disabled={sharing}
                className="px-3 py-1.5 text-sm font-medium text-white bg-indigo-600 rounded-md hover:bg-indigo-700 disabled:opacity-50"
              >
                {sharing ? 'Sharing…' : 'Share'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
