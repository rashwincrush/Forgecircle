import React, { useState, useEffect } from 'react';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import LoadingSpinner from '../common/LoadingSpinner';
import { Link } from 'react-router-dom';
import logger from '../../utils/logger';
import { normalizeStatus, STATUS_BADGE_CLASS, STATUS_LABEL, STATUS_ICON } from '../../utils/applicationStatus';
import OfferLetterView from './OfferLetterView';
import OfferLetterActions from './OfferLetterActions';
import ApplicationWithdraw from './ApplicationWithdraw';

// Normalize resume value (path or legacy public URL) into a storage path
const getResumePathFromValue = (value) => {
  if (!value) return null;

  // New style: plain key/path like "userId/uuid-file.pdf"
  if (!/^https?:\/\//i.test(value)) {
    return value;
  }

  // Legacy style: full public URL containing "/storage/v1/object/public/resumes/<key>"
  const match = value.match(/\/storage\/v1\/object\/public\/resumes\/(.+)$/);
  if (match && match[1]) {
    return match[1];
  }

  return null;
};

const JobApplicationStatus = () => {
  const { user } = useAuth();
  const offerLettersEnabled = useFeatureFlag('offer_letters_enabled');
  const [applications, setApplications] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  // Offer letter state
  const [offerLetters, setOfferLetters] = useState({});
  const [showOfferModal, setShowOfferModal] = useState(false);
  const [selectedOffer, setSelectedOffer] = useState(null);

  useEffect(() => {
    const fetchApplications = async () => {
      if (!user) return;

      try {
        setLoading(true);
        const { data, error } = await supabase
          .from('job_applications')
          .select(`
            id,
            created_at,
            status,
            resume_url,
            rejection_reason,
            jobs:job_id!inner (id, title, company_name, source_type)
          `)
          .eq('applicant_id', user.id)
          .order('created_at', { ascending: false });

        if (error) throw error;
        const rows = Array.isArray(data) ? data : [];

        const enriched = await Promise.all(rows.map(async (row) => {
          const out = { ...row };
          try {
            const path = getResumePathFromValue(row.resume_url || '');
            if (path) {
              const { data: signed, error: signErr } = await supabase
                .storage
                .from('resumes')
                .createSignedUrl(path, 60 * 60);
              if (!signErr && signed?.signedUrl) {
                out._resume_signed_url = signed.signedUrl;
              }
            }
          } catch (_) { /* ignore */ }
          return out;
        }));

        setApplications(enriched);

        // Fetch offer letters for applications with 'offered' status
        const offeredApps = enriched.filter(app => normalizeStatus(app.status) === 'offered');
        if (offeredApps.length > 0) {
          await fetchOfferLetters(offeredApps);
        }
      } catch (err) {
        setError('Failed to fetch application status.');
        logger.error('Error fetching applications:', err);
      } finally {
        setLoading(false);
      }
    };

    fetchApplications();
  }, [user]);

  // Fetch offer letters for offered applications
  const fetchOfferLetters = async (offeredApps) => {
    try {
      const offers = {};
      for (const app of offeredApps) {
        const { data, error } = await supabase.rpc('get_offer_letter_for_applicant', {
          p_application_id: app.id,
        });

        if (!error && data?.success) {
          offers[app.id] = data.offer;
        }
      }
      setOfferLetters(offers);
    } catch (err) {
      logger.error('Error fetching offer letters:', err);
    }
  };

  // Handle application withdrawal
  const handleWithdraw = (applicationId) => {
    setApplications(apps =>
      apps.map(app => (app.id === applicationId ? { ...app, status: 'withdrawn' } : app))
    );
  };

  // Check if application can be withdrawn
  const canWithdraw = (status) => {
    const normalized = normalizeStatus(status);
    return !['rejected', 'hired', 'withdrawn'].includes(normalized);
  };

  // Open offer letter modal
  const viewOfferLetter = (appId) => {
    const offer = offerLetters[appId];
    if (!offer) {
      return;
    }
    setSelectedOffer(offer);
    setShowOfferModal(true);
  };

  if (loading) {
    return <LoadingSpinner message="Loading your applications..." />;
  }

  if (error) {
    return <div className="text-center py-10 text-red-500">{error}</div>;
  }

  return (
    <div className="container mx-auto px-4 py-8">
      <h1 className="text-3xl font-bold mb-6">My Job Applications</h1>
      {applications.length === 0 ? (
        <div className="text-center py-16">
          <p className="text-gray-500 mb-4">You have not applied to any jobs yet.</p>
          <Link
            to="/jobs"
            className="inline-flex items-center gap-2 px-4 py-2 rounded-lg bg-ocean-600 text-white text-sm font-medium hover:bg-ocean-700"
          >
            Browse Jobs
          </Link>
        </div>
      ) : (
        <div className="bg-white shadow-md rounded-lg overflow-hidden">
          <ul className="divide-y divide-gray-200">
            {applications.map((app) => (
              <li key={app.id} className="p-4 hover:bg-gray-50">
                <div className="flex items-start justify-between">
                  <div className="flex-1">
                    <Link to={`/jobs/${app.jobs?.id || app.job_id}`} className="block">
                      <p className="text-lg font-semibold text-blue-600">{app.jobs?.title || 'Job'}</p>
                    </Link>
                    <p className="text-sm text-gray-600">{app.jobs?.company_name || ''}</p>
                    <p className="text-xs text-gray-500 mt-1">Applied on: {new Date(app.created_at).toLocaleDateString()}</p>
                    {app._resume_signed_url && (
                      <a href={app._resume_signed_url} target="_blank" rel="noopener noreferrer" className="text-xs text-ocean-600 hover:underline">
                        View Resume
                      </a>
                    )}

                    {/* Withdraw button for active applications */}
                    {canWithdraw(app.status) && (
                      <div className="mt-2">
                        <ApplicationWithdraw
                          applicationId={app.id}
                          jobTitle={app.jobs?.title}
                          onWithdraw={handleWithdraw}
                        />
                      </div>
                    )}

                    {/* GAP 1 FIX: Display rejection reason if status is rejected */}
                    {normalizeStatus(app.status) === 'rejected' && (
                      <div className="mt-3 p-3 bg-red-50 border border-red-100 rounded-lg">
                        <p className="text-sm font-medium text-red-800 mb-1">
                          <svg className="w-4 h-4 inline mr-1" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                            <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M13 16h-1v-4h-1m1-4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z" />
                          </svg>
                          Feedback from employer:
                        </p>
                        {app.rejection_reason ? (
                          <p className="text-sm text-red-700 italic">
                            "{app.rejection_reason}"
                          </p>
                        ) : (
                          <p className="text-sm text-red-600/70">
                            No feedback provided
                          </p>
                        )}
                      </div>
                    )}

                    {/* Offer Letter Banner for Offered Status */}
                    {offerLettersEnabled && normalizeStatus(app.status) === 'offered' && offerLetters[app.id] && (
                      <div className="mt-3 p-3 bg-purple-50 border border-purple-200 rounded-lg">
                        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2">
                          <div>
                            <p className="text-sm font-semibold text-purple-900">
                              Offer Received!
                            </p>
                            {offerLetters[app.id]?.file_name && (
                              <p className="text-xs text-purple-600 mt-0.5">
                                {offerLetters[app.id].file_name}
                              </p>
                            )}
                            {offerLetters[app.id]?.notes && (
                              <p className="text-xs text-purple-600 mt-1 italic">
                                &ldquo;{offerLetters[app.id].notes}&rdquo;
                              </p>
                            )}
                          </div>
                          <div className="flex flex-wrap gap-2 mt-2 sm:mt-0">
                            <button
                              onClick={() => viewOfferLetter(app.id)}
                              className="inline-flex items-center px-2 py-1 text-xs font-medium text-purple-700 bg-white border border-purple-300 rounded hover:bg-purple-50 transition-colors"
                            >
                              View Offer
                            </button>
                            <OfferLetterActions
                              applicationId={app.id}
                              offerId={offerLetters[app.id]?.id}
                              offerStatus={offerLetters[app.id]?.status}
                              onRespond={(response, message) => {
                                // Update local state
                                setApplications(apps =>
                                  apps.map(a => a.id === app.id ? { ...a, status: response === 'accepted' ? 'hired' : 'withdrawn' } : a)
                                );
                                // Update offer letter status
                                setOfferLetters(prev => ({
                                  ...prev,
                                  [app.id]: { ...prev[app.id], status: response }
                                }));
                              }}
                            />
                          </div>
                        </div>
                      </div>
                    )}
                  </div>
                  <div className="flex-shrink-0 ml-4">
                    {(() => {
                      const canonical = normalizeStatus(app.status);
                      return (
                        <span className={`px-3 py-1 inline-flex items-center gap-1 text-sm font-medium rounded-full ${STATUS_BADGE_CLASS[canonical]}`}>
                          <svg className="w-4 h-4 flex-shrink-0" fill="currentColor" viewBox="0 0 20 20" aria-hidden="true">
                            <path fillRule="evenodd" d={STATUS_ICON[canonical]} clipRule="evenodd" />
                          </svg>
                          {STATUS_LABEL[canonical]}
                          <span className="sr-only">Status: {STATUS_LABEL[canonical]}</span>
                        </span>
                      );
                    })()}
                  </div>
                </div>
              </li>
            ))}
          </ul>
        </div>
      )}

      {/* Offer Letter Modal */}
      {offerLettersEnabled && <OfferLetterView
        offer={selectedOffer}
        isOpen={showOfferModal}
        onClose={() => setShowOfferModal(false)}
        onViewed={() => {
          // Optionally mark as viewed in local state
          if (selectedOffer?.application_id) {
            setOfferLetters(prev => ({
              ...prev,
              [selectedOffer.application_id]: { ...prev[selectedOffer.application_id], status: 'viewed' }
            }));
          }
        }}
      />}
    </div>
  );
};

export default JobApplicationStatus;
