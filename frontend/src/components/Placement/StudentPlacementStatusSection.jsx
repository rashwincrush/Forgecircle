/**
 * StudentPlacementStatusSection — Own application status, eligibility, and interviews
 * FADOS V4 Phase 2
 */

import React, { useEffect, useState, useRef } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { fetchMyPlacementApplications, checkStudentEligibilityForDrive, fetchMyPlacementOffers, respondToPlacementOffer } from '../../api/placementApi';
import OfferLetterActions from '../Jobs/OfferLetterActions';

const STATUS_LABELS = {
  applied: 'Applied',
  in_review: 'Under Review',
  shortlisted: 'Shortlisted',
  interview_scheduled: 'Interview Scheduled',
  interview_completed: 'Interview Completed',
  offered: 'Offered',
  hired: 'Hired',
  rejected: 'Rejected',
  withdrawn: 'Withdrawn',
};

export default function StudentPlacementStatusSection() {
  const { user } = useAuth();
  const [applications, setApplications] = useState([]);
  const [eligibility, setEligibility] = useState({});
  const [offers, setOffers] = useState([]);
  const [loading, setLoading] = useState(true);
  const lastUserIdRef = useRef(null);

  useEffect(() => {
    const load = async () => {
      if (!user?.id) return;
      if (lastUserIdRef.current === user.id) return;
      lastUserIdRef.current = user.id;
      setLoading(true);
      const [appsRes, offersRes] = await Promise.all([
        fetchMyPlacementApplications(user.id),
        fetchMyPlacementOffers(user.id),
      ]);
      if (!appsRes.error && appsRes.data) {
        setApplications(appsRes.data);
        const eligibilityMap = {};
        await Promise.all(
          appsRes.data.map(async (app) => {
            if (app.placement_drive_id) {
              const { data: eligible } = await checkStudentEligibilityForDrive(
                app.placement_drive_id,
                app.job_id
              );
              eligibilityMap[app.id] = eligible;
            }
          })
        );
        setEligibility(eligibilityMap);
      }
      if (!offersRes.error && offersRes.data) {
        setOffers(offersRes.data);
      }
      setLoading(false);
    };
    load();
  }, [user?.id]);

  const handleOfferRespond = async (offerId, response) => {
    const { error } = await respondToPlacementOffer(offerId, response);
    if (!error) {
      // Refresh offers
      const { data } = await fetchMyPlacementOffers(user.id);
      if (data) setOffers(data);
      // Refresh applications to update placement_status
      const { data: apps } = await fetchMyPlacementApplications(user.id);
      if (apps) setApplications(apps);
    }
  };

  const interviews = applications.filter((a) => a.interview_scheduled_at);

  if (loading) {
    return (
      <div className="bg-white rounded-lg shadow p-6" data-testid="student-placement-status">
        <div className="flex justify-center">
          <div className="animate-spin rounded-full h-6 w-6 border-b-2 border-indigo-500"></div>
        </div>
      </div>
    );
  }

  if (applications.length === 0) {
    return (
      <div className="bg-white rounded-lg shadow p-6" data-testid="student-placement-status">
        <h2 className="text-lg font-semibold mb-2">Placement Applications</h2>
        <p className="text-gray-500">You have not applied to any placement drive jobs yet.</p>
      </div>
    );
  }

  return (
    <div className="bg-white rounded-lg shadow p-6 space-y-6" data-testid="student-placement-status">
      <h2 className="text-lg font-semibold">Placement Applications</h2>

      <div className="overflow-x-auto">
        <table className="min-w-full divide-y divide-gray-200">
          <thead className="bg-gray-50">
            <tr>
              <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Job</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Status</th>
              <th className="px-4 py-2 text-left text-xs font-medium text-gray-500 uppercase">Eligible</th>
            </tr>
          </thead>
          <tbody className="bg-white divide-y divide-gray-200">
            {applications.map((app) => (
              <tr key={app.id}>
                <td className="px-4 py-2 text-sm text-gray-900">{app.jobs?.title || app.job_id}</td>
                <td className="px-4 py-2 text-sm text-gray-500 capitalize">
                  {STATUS_LABELS[app.placement_status] || app.placement_status}
                </td>
                <td className="px-4 py-2 text-sm text-gray-500">
                  {eligibility[app.id] === true ? 'Yes' : eligibility[app.id] === false ? 'No' : 'Pending'}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {interviews.length > 0 && (
        <div>
          <h3 className="text-md font-semibold mb-2">Upcoming Interviews</h3>
          <ul className="divide-y divide-gray-200">
            {interviews.map((app) => (
              <li key={app.id} className="py-3">
                <div className="text-sm font-medium text-gray-900">{app.jobs?.title || app.job_id}</div>
                <div className="text-xs text-gray-500">
                  Round {app.interview_round || 1} · {new Date(app.interview_scheduled_at).toLocaleString()}
                </div>
              </li>
            ))}
          </ul>
        </div>
      )}

      {/* Placement Offers */}
      {offers.length > 0 && (
        <div>
          <h3 className="text-md font-semibold mb-2">Placement Offers</h3>
          <div className="space-y-3">
            {offers.map((offer) => (
              <div key={offer.id} className="bg-green-50 border border-green-200 rounded-lg p-4">
                <div className="flex justify-between items-start">
                  <div className="flex-1">
                    <div className="text-sm font-medium text-gray-900">
                      {offer.jobs?.title || 'Job'} at {offer.jobs?.company_name || '—'}
                    </div>
                    <div className="mt-1 text-sm text-gray-600 space-y-1">
                      {offer.role && <div><span className="font-medium">Role:</span> {offer.role}</div>}
                      {offer.ctc && <div><span className="font-medium">CTC:</span> ₹{Number(offer.ctc).toLocaleString('en-IN')}</div>}
                      {offer.location && <div><span className="font-medium">Location:</span> {offer.location}</div>}
                      {offer.joining_date && <div><span className="font-medium">Joining:</span> {new Date(offer.joining_date).toLocaleDateString()}</div>}
                    </div>
                  </div>
                  <div className="ml-4">
                    <OfferLetterActions
                      applicationId={offer.application_id}
                      offerId={offer.id}
                      offerStatus={offer.status}
                      onRespond={(response) => handleOfferRespond(offer.id, response)}
                    />
                  </div>
                </div>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}
