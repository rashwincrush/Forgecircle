/**
 * StudentPlacementStatusSection — Own application status, eligibility, and interviews
 * ForgeRouter V4 Phase 2
 */

import React, { useEffect, useState, useRef } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { fetchMyPlacementApplications, checkStudentEligibilityForDrive, fetchMyPlacementOffers, respondToPlacementOffer, withdrawPlacementApplication, applyToPlacementDrive, submitEligibilityAppeal } from '../../api/placementApi';
import { supabase } from '../../utils/supabase';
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
  offer_declined: 'Offer Declined',
  withdrawn: 'Withdrawn',
};

const NEXT_STEPS = {
  applied: 'Wait for your application to be reviewed',
  in_review: 'Wait for shortlisting decision',
  shortlisted: 'Wait for interview scheduling',
  interview_scheduled: 'Attend your scheduled interview',
  interview_completed: 'Wait for offer decision',
  offered: 'Review and respond to your offer',
  hired: 'Congratulations! Prepare for onboarding',
  rejected: 'No further action required',
  withdrawn: 'No further action required',
};

const fmtDate = (iso) => {
  if (!iso) return '';
  try {
    return new Date(iso).toLocaleDateString(undefined, { year: 'numeric', month: 'short', day: 'numeric' });
  } catch {
    return '';
  }
};

const fmtDateTime = (iso) => {
  if (!iso) return '';
  try {
    return new Date(iso).toLocaleString(undefined, { year: 'numeric', month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' });
  } catch {
    return '';
  }
};

/**
 * Build a vertical timeline of status milestones for an application using
 * the fields available on the application object (no separate history table).
 */
function buildTimeline(app) {
  const events = [];
  events.push({
    key: 'applied',
    label: `Applied on ${fmtDate(app.created_at)}`,
    reached: true,
  });

  if (app.interview_scheduled_at) {
    events.push({
      key: 'interview_scheduled',
      label: `Interview scheduled for ${fmtDateTime(app.interview_scheduled_at)}`,
      reached: true,
    });
  }

  if (app.interview_feedback) {
    events.push({
      key: 'interview_completed',
      label: 'Interview completed',
      reached: true,
    });
  }

  if (app.placement_status === 'offered') {
    events.push({
      key: 'offered',
      label: 'Offer received',
      reached: true,
    });
  }

  if (app.placement_status === 'hired') {
    events.push({
      key: 'hired',
      label: 'Hired!',
      reached: true,
    });
  }

  if (app.placement_status === 'rejected') {
    events.push({
      key: 'rejected',
      label: 'Application rejected',
      reached: true,
    });
  }

  if (app.placement_status === 'withdrawn') {
    events.push({
      key: 'withdrawn',
      label: 'Application withdrawn',
      reached: true,
    });
  }

  return events;
}

const isCurrentEvent = (evt, app) => evt.key === app.placement_status;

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

  const handleViewOfferLetter = async (offer) => {
    if (!offer.file_path) return;
    const { data } = await supabase.storage
      .from('offer-letters')
      .createSignedUrl(offer.file_path, 3600);
    if (data?.signedUrl) window.open(data.signedUrl, '_blank');
  };

  // PLM-03: Withdraw placement application
  const [withdrawingId, setWithdrawingId] = useState(null);
  const handleWithdraw = async (applicationId) => {
    if (!window.confirm('Are you sure you want to withdraw this application? This action cannot be undone.')) return;
    setWithdrawingId(applicationId);
    try {
      const { error } = await withdrawPlacementApplication(applicationId);
      if (error) {
        alert(`Failed to withdraw: ${error.message}`);
      } else {
        // Refresh applications
        const { data: apps } = await fetchMyPlacementApplications(user.id);
        if (apps) setApplications(apps);
      }
    } catch (err) {
      alert(`Failed to withdraw: ${err.message || 'Unknown error'}`);
    } finally {
      setWithdrawingId(null);
    }
  };

  // S6: Re-apply after withdrawal
  const [reapplyingId, setReapplyingId] = useState(null);
  const handleReapply = async (app) => {
    if (!window.confirm('Are you sure you want to re-apply to this job?')) return;
    setReapplyingId(app.id);
    try {
      const { error } = await applyToPlacementDrive(app.placement_drive_id, app.job_id, user.id);
      if (error) {
        alert(`Failed to re-apply: ${error.message}`);
      } else {
        const { data: apps } = await fetchMyPlacementApplications(user.id);
        if (apps) setApplications(apps);
      }
    } catch (err) {
      alert(`Failed to re-apply: ${err.message || 'Unknown error'}`);
    } finally {
      setReapplyingId(null);
    }
  };

  // S8: Submit eligibility appeal
  const [appealingId, setAppealingId] = useState(null);
  const handleAppeal = async (app) => {
    const reason = window.prompt('Please enter the reason for your eligibility appeal:');
    if (!reason || !reason.trim()) return;
    setAppealingId(app.id);
    try {
      const { error } = await submitEligibilityAppeal(app.placement_drive_id, app.job_id, reason);
      if (error) {
        alert(`Failed to submit appeal: ${error.message}`);
      } else {
        alert('Your appeal has been submitted. The placement office will review it and contact you.');
      }
    } catch (err) {
      alert(`Failed to submit appeal: ${err.message || 'Unknown error'}`);
    } finally {
      setAppealingId(null);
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

      <div className="space-y-4">
        {applications.map((app) => {
          const timeline = buildTimeline(app);
          const nextStep = NEXT_STEPS[app.placement_status];
          return (
            <div
              key={app.id}
              data-testid={`application-timeline-${app.id}`}
              className="border border-gray-200 rounded-lg p-4"
            >
              <div className="flex flex-col sm:flex-row justify-between items-start gap-2 mb-3">
                <div className="flex-1 min-w-0">
                  <div className="text-sm font-semibold text-gray-900">
                    {app.jobs?.title || app.job_id}
                  </div>
                  <div className="text-xs text-gray-500">
                    Current status:{' '}
                    <span className="font-medium text-gray-700">
                      {STATUS_LABELS[app.placement_status] || app.placement_status}
                    </span>
                  </div>
                </div>
                <span
                  className={`px-2 py-1 rounded-full text-xs font-medium capitalize ${
                    app.placement_status === 'rejected'
                      ? 'bg-red-100 text-red-800'
                      : app.placement_status === 'offer_declined'
                      ? 'bg-orange-100 text-orange-800'
                      : app.placement_status === 'hired' || app.placement_status === 'offered'
                      ? 'bg-green-100 text-green-800'
                      : 'bg-gray-100 text-gray-700'
                  }`}
                >
                  {STATUS_LABELS[app.placement_status] || app.placement_status}
                </span>
              </div>

              {/* Vertical timeline */}
              <ol className="relative border-l border-gray-200 ml-2 space-y-3">
                {timeline.map((evt) => {
                  const current = isCurrentEvent(evt, app);
                  return (
                    <li key={evt.key} className="ml-4">
                      <span
                        className={`absolute -left-[7px] flex items-center justify-center w-3.5 h-3.5 rounded-full ring-2 ring-white ${
                          current
                            ? 'bg-indigo-600'
                            : evt.key === 'rejected'
                            ? 'bg-red-500'
                            : evt.key === 'hired' || evt.key === 'offered'
                            ? 'bg-green-500'
                            : 'bg-gray-300'
                        }`}
                      />
                      <div
                        className={`text-sm ${
                          current ? 'font-semibold text-indigo-700' : 'text-gray-700'
                        }`}
                      >
                        {evt.label}
                        {current && (
                          <span className="ml-2 text-xs font-normal text-indigo-500">
                            (current)
                          </span>
                        )}
                      </div>
                    </li>
                  );
                })}
              </ol>

              {nextStep && (
                <div className="mt-3 text-xs text-gray-500 bg-gray-50 rounded-md px-3 py-2">
                  <span className="font-medium">Next steps:</span> {nextStep}
                </div>
              )}

              {/* PLM-03: Withdraw button for active applications */}
              {['applied', 'in_review', 'shortlisted', 'interview_scheduled', 'interview_completed'].includes(app.placement_status) && (
                <div className="mt-3 flex justify-end gap-3">
                  {/* S8: Appeal button for ineligible applications */}
                  {eligibility[app.id] === false && (
                    <button
                      onClick={() => handleAppeal(app)}
                      disabled={appealingId === app.id}
                      data-testid={`appeal-${app.id}`}
                      className="text-xs font-medium text-slate-600 hover:text-slate-800 disabled:opacity-50"
                    >
                      {appealingId === app.id ? 'Submitting...' : 'Request Appeal'}
                    </button>
                  )}
                  <button
                    onClick={() => handleWithdraw(app.id)}
                    disabled={withdrawingId === app.id}
                    data-testid={`withdraw-application-${app.id}`}
                    className="text-xs font-medium text-red-600 hover:text-red-800 disabled:opacity-50"
                  >
                    {withdrawingId === app.id ? 'Withdrawing...' : 'Withdraw Application'}
                  </button>
                </div>
              )}

              {/* S6: Re-apply button for withdrawn applications */}
              {app.placement_status === 'withdrawn' && (
                <div className="mt-3 flex justify-end">
                  <button
                    onClick={() => handleReapply(app)}
                    disabled={reapplyingId === app.id}
                    data-testid={`reapply-${app.id}`}
                    className="text-xs font-medium text-indigo-600 hover:text-indigo-800 disabled:opacity-50"
                  >
                    {reapplyingId === app.id ? 'Re-applying...' : 'Re-apply'}
                  </button>
                </div>
              )}
            </div>
          );
        })}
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
                <div className="flex flex-col sm:flex-row justify-between items-start gap-4">
                  <div className="flex-1 min-w-0">
                    <div className="text-sm font-medium text-gray-900">
                      {offer.jobs?.title || 'Job'} at {offer.jobs?.company_name || '—'}
                    </div>
                    <div className="mt-1 text-sm text-gray-600 space-y-1">
                      {offer.role && <div><span className="font-medium">Role:</span> {offer.role}</div>}
                      {offer.ctc && <div><span className="font-medium">CTC:</span> ₹{Number(offer.ctc).toLocaleString('en-IN')}</div>}
                      {offer.location && <div><span className="font-medium">Location:</span> {offer.location}</div>}
                      {offer.joining_date && <div><span className="font-medium">Joining:</span> {new Date(offer.joining_date).toLocaleDateString()}</div>}
                      {/* PLM-04: Offer deadline countdown */}
                      {offer.expires_at && offer.status === 'sent' && (() => {
                        const expiry = new Date(offer.expires_at);
                        const now = new Date();
                        const diffMs = expiry.getTime() - now.getTime();
                        const diffHours = Math.floor(diffMs / (1000 * 60 * 60));
                        const diffDays = Math.floor(diffHours / 24);
                        const isExpired = diffMs <= 0;
                        const isUrgent = !isExpired && diffHours <= 48;
                        return (
                          <div className={`mt-2 rounded-md px-3 py-2 text-xs font-medium ${
                            isExpired
                              ? 'bg-red-100 text-red-800'
                              : isUrgent
                              ? 'bg-slate-100 text-slate-800'
                              : 'bg-blue-50 text-blue-700'
                          }`} data-testid={`offer-deadline-${offer.id}`}>
                            {isExpired ? (
                              <span>This offer has expired. Please contact your placement officer.</span>
                            ) : isUrgent ? (
                              <span>Respond within {diffHours} hour{diffHours !== 1 ? 's' : ''}! Offer expires on {expiry.toLocaleDateString()}.</span>
                            ) : (
                              <span>Offer expires in {diffDays} day{diffDays !== 1 ? 's' : ''} ({expiry.toLocaleDateString()}).</span>
                            )}
                          </div>
                        );
                      })()}
                    </div>
                    {offer.file_path && (
                      <button
                        onClick={() => handleViewOfferLetter(offer)}
                        data-testid={`view-offer-letter-${offer.id}`}
                        className="mt-3 inline-flex items-center px-3 py-1.5 rounded-md text-sm font-medium text-indigo-700 bg-indigo-50 hover:bg-indigo-100"
                      >
                        View Offer Letter
                      </button>
                    )}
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
