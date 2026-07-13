/**
 * AlumniReferralSummarySection -- Alumni self-view of shared leads and impact
 * Reuses jobs.shared_by_profile_id + alumni_referrals (Phase 3B)
 * FADOS V4
 */

import React, { useEffect, useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { fetchMySharedLeads, fetchMyReferralImpact } from '../../api/placementApi';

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

  useEffect(() => {
    const load = async () => {
      if (!user?.id) return;
      setLoading(true);
      const [leadsRes, impactRes] = await Promise.all([
        fetchMySharedLeads(user.id),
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
                  <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Outcome</th>
                  <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Drive</th>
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
                    <td className="px-4 py-2">
                      {lead.outcome_status ? (
                        <span className={`px-2 py-1 rounded-full text-xs font-medium capitalize ${OUTCOME_BADGE[lead.outcome_status] || 'bg-gray-100 text-gray-800'}`}>
                          {lead.outcome_status}
                        </span>
                      ) : (
                        <span className="text-xs text-gray-400">—</span>
                      )}
                    </td>
                    <td className="px-4 py-2 text-sm text-gray-500">
                      {lead.placement_drive_id ? 'Linked' : '—'}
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
