/**
 * AdminDriveOffersPage -- Manage placement offers for a drive
 * Reuses offer_letters table (Phase 3B)
 * ForgeRouter V4
 */

import React, { useEffect, useState, useCallback, useRef } from 'react';
import { useParams, Link } from 'react-router-dom';
import { supabase } from '../../../utils/supabase';
import { useFocusTrap } from '../../../hooks/useFocusTrap';
import {
  fetchPlacementDrive,
  fetchDriveApplicants,
  createPlacementOffer,
  fetchPlacementOffersForDrive,
  withdrawPlacementOffer,
  notifyOfferCreated,
} from '../../../api/placementApi';
import { logActivity } from '../../../utils/activityLogger';
import { useNotification } from '../../../hooks/useNotification';
import { buildOfferLetterPath } from '../../../utils/storagePath';
import PlacementFeatureGate from '../../Placement/PlacementFeatureGate';
import OfferDetailsForm from '../../Placement/OfferDetailsForm';
import OfferLetterView from '../../Jobs/OfferLetterView';
import { ConfirmationDialog } from '../../shared';
import { BellIcon } from '@heroicons/react/24/outline';
import { usePermissions } from '../../../hooks/usePermissions';

export default function AdminDriveOffersPage({ embedded = false }) {
  const { id } = useParams();
  const { showSuccess, showError } = useNotification();
  const [drive, setDrive] = useState(null);
  const [offers, setOffers] = useState([]);
  const [applicants, setApplicants] = useState([]);
  const [loading, setLoading] = useState(true);
  const [loadingIds, setLoadingIds] = useState(new Set());
  const [offerModal, setOfferModal] = useState(null);
  const [viewOffer, setViewOffer] = useState(null);
  // P1 fix: Focus trap for modal accessibility
  const offerModalRef = useRef(null);
  useFocusTrap(offerModalRef, !!offerModal, () => setOfferModal(null));
  const [confirmWithdraw, setConfirmWithdraw] = useState(null);

  const loadAll = useCallback(async () => {
    setLoading(true);
    const [driveRes, offersRes, applicantsRes] = await Promise.all([
      fetchPlacementDrive(id),
      fetchPlacementOffersForDrive(id),
      fetchDriveApplicants(id),
    ]);

    if (driveRes.error) {
      showError('Failed to load drive');
    } else {
      setDrive(driveRes.data);
    }

    if (offersRes.error) {
      showError(`Failed to load offers: ${offersRes.error.message}`);
    } else {
      setOffers(offersRes.data || []);
    }

    if (applicantsRes.error) {
      showError(`Failed to load applicants: ${applicantsRes.error.message}`);
    } else {
      setApplicants(applicantsRes.data || []);
    }
    setLoading(false);
  }, [id, showError]);

  useEffect(() => {
    loadAll();
  }, [loadAll]);

  const eligibleApplicants = applicants.filter(
    (a) => a.placement_status === 'interview_completed' && !offers.some((o) => o.application_id === a.application_id)
  );

  const handleCreateOffer = async (formData, file) => {
    if (!offerModal) return;
    setLoadingIds((prev) => new Set(prev).add(offerModal.application_id));

    let filePath = null;
    let fileName = null;

    if (file) {
      const tenantId = drive?.tenant_id;
      if (!tenantId) {
        showError('Drive tenant is not available');
        return;
      }
      const uploadPath = buildOfferLetterPath(tenantId, offerModal.application_id, `${Date.now()}-${file.name}`);
      const { error: uploadError } = await supabase.storage
        .from('offer-letters')
        .upload(uploadPath, file);
      if (uploadError) {
        showError(`Upload failed: ${uploadError.message}`);
        setLoadingIds((prev) => {
          const next = new Set(prev);
          next.delete(offerModal.application_id);
          return next;
        });
        return;
      }
      filePath = uploadPath;
      fileName = file.name;
    }

    const { error } = await createPlacementOffer({
      p_application_id: offerModal.application_id,
      p_file_path: filePath,
      p_file_name: fileName,
      p_notes: formData.notes || null,
      p_ctc: formData.ctc ? Number(formData.ctc) : null,
      p_role: formData.role || null,
      p_location: formData.location || null,
      p_joining_date: formData.joining_date || null,
    });

    setLoadingIds((prev) => {
      const next = new Set(prev);
      next.delete(offerModal.application_id);
      return next;
    });

    if (error) {
      showError(`Failed to create offer: ${error.message}`);
    } else {
      showSuccess('Offer created successfully');
      const applicantId = offerModal?.applicant_id;
      if (applicantId) {
        await notifyOfferCreated(applicantId, drive?.title || 'placement drive', formData.role, formData.ctc);
      }
      await logActivity({ action: 'placement_offer_created', meta: { application_id: offerModal.application_id, role: formData.role } });
      setOfferModal(null);
      loadAll();
    }
  };

  const handleWithdraw = async (offerId) => {
    setLoadingIds((prev) => new Set(prev).add(offerId));
    const { error } = await withdrawPlacementOffer(offerId);
    setLoadingIds((prev) => {
      const next = new Set(prev);
      next.delete(offerId);
      return next;
    });

    if (error) {
      showError(`Failed to withdraw: ${error.message}`);
    } else {
      showSuccess('Offer withdrawn');
      loadAll();
    }
  };

  const handleViewOffer = async (offer) => {
    if (!offer.file_path) {
      setViewOffer(offer);
      return;
    }
    try {
      const { data, error: signError } = await supabase.storage
        .from('offer-letters')
        .createSignedUrl(offer.file_path, 3600);
      if (signError || !data?.signedUrl) {
        showError(`Failed to load offer letter: ${signError?.message || 'Unknown error'}`);
        return;
      }
      setViewOffer({ ...offer, signedUrl: data.signedUrl });
    } catch (err) {
      showError(`Failed to load offer letter: ${err.message || 'Unknown error'}`);
    }
  };

  const notificationIndicator = (status) => {
    if (status === 'sent') {
      return (
        <span title="Pending notification" className="inline-flex items-center" data-testid={`offer-notification-${status}`}>
          <BellIcon className="h-4 w-4 text-gray-400" />
        </span>
      );
    }
    if (status === 'viewed') {
      return (
        <span title="Student viewed" className="inline-flex items-center" data-testid={`offer-notification-${status}`}>
          <BellIcon className="h-4 w-4 text-green-500" />
        </span>
      );
    }
    if (status === 'accepted') {
      return (
        <span title="Student accepted" className="inline-flex items-center" data-testid={`offer-notification-${status}`}>
          <BellIcon className="h-4 w-4 text-green-600" />
        </span>
      );
    }
    if (status === 'declined') {
      return (
        <span title="Student declined" className="inline-flex items-center" data-testid={`offer-notification-${status}`}>
          <BellIcon className="h-4 w-4 text-red-500" />
        </span>
      );
    }
    return null;
  };

  const statusBadge = (status) => {
    const map = {
      sent: 'bg-purple-100 text-purple-800',
      viewed: 'bg-blue-100 text-blue-800',
      accepted: 'bg-green-100 text-green-800',
      declined: 'bg-gray-100 text-gray-800',
      withdrawn: 'bg-red-100 text-red-800',
      expired: 'bg-slate-100 text-slate-800',
    };
    return (
      <span className={`px-2 py-1 rounded-full text-xs font-medium capitalize ${map[status] || 'bg-gray-100 text-gray-800'}`}>
        {status}
      </span>
    );
  };

  // RCA-A3 fix: Defense-in-depth — verify placement staff role at component level.
  // Placement officers are NOT admins — check isPlacementStaff, not isAdminLike.
  const { isPlacementStaff } = usePermissions();
  if (!isPlacementStaff) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-ocean-500"></div>
      </div>
    );
  }

  return (
    <PlacementFeatureGate>
      <div className={embedded ? 'space-y-6' : 'container mx-auto p-4 space-y-6'}>
        {!embedded && (
          <div className="flex justify-between items-center mb-6">
            <div>
              <h1 className="text-2xl font-bold">Offers</h1>
              {drive && <p className="text-sm text-gray-600">{drive.title}</p>}
            </div>
            <div className="space-x-2">
              <Link to={`/placement-staff/drives/${id}`} className="text-gray-600 hover:text-gray-900">← Back</Link>
            </div>
          </div>
        )}

        {/* Existing Offers */}
        <div className="bg-white rounded-lg shadow overflow-hidden">
          <div className="px-6 py-4 border-b border-gray-200">
            <h2 className="text-lg font-semibold">Placement Offers ({offers.length})</h2>
          </div>
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-gray-200">
              <thead className="bg-gray-50">
                <tr>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Student</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Job</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Role</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">CTC</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Status</th>
                  <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Actions</th>
                </tr>
              </thead>
              <tbody className="bg-white divide-y divide-gray-200">
                {offers.length === 0 && (
                  <tr>
                    <td colSpan={6} className="px-6 py-8 text-center text-gray-500">
                      No offers created yet.
                      <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                        Use the &quot;Add Offer&quot; button above to record a placement offer for a student.
                      </div>
                    </td>
                  </tr>
                )}
                {offers.map((offer) => (
                  <tr key={offer.id}>
                    <td className="px-6 py-4 whitespace-nowrap">
                      <div className="text-sm font-medium text-gray-900">
                        {offer.applicant?.full_name || '—'}
                      </div>
                      <div className="text-xs text-gray-500">{offer.applicant?.email}</div>
                    </td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                      {offer.jobs?.title || '—'}
                    </td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                      {offer.role || '—'}
                    </td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                      {offer.ctc ? `₹${Number(offer.ctc).toLocaleString('en-IN')}` : '—'}
                    </td>
                    <td className="px-6 py-4 whitespace-nowrap">
                      <div className="flex items-center space-x-2">
                        {statusBadge(offer.status)}
                        {notificationIndicator(offer.status)}
                      </div>
                    </td>
                    <td className="px-6 py-4 whitespace-nowrap text-sm font-medium space-x-2">
                      {offer.file_path && (
                        <button
                          onClick={() => handleViewOffer(offer)}
                          className="text-ocean-600 hover:text-ocean-900 min-h-[44px]"
                          data-testid={`view-offer-${offer.id}`}
                        >
                          View
                        </button>
                      )}
                      {['sent', 'viewed'].includes(offer.status) && (
                        <button
                          onClick={() => setConfirmWithdraw(offer)}
                          disabled={loadingIds.has(offer.id)}
                          className="text-red-600 hover:text-red-900 min-h-[44px]"
                        >
                          Withdraw
                        </button>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>

        {/* Eligible Applicants to Offer */}
        {eligibleApplicants.length > 0 && (
          <div className="bg-white rounded-lg shadow overflow-hidden">
            <div className="px-6 py-4 border-b border-gray-200">
              <h2 className="text-lg font-semibold">Eligible to Offer ({eligibleApplicants.length})</h2>
            </div>
            <div className="overflow-x-auto">
              <table className="min-w-full divide-y divide-gray-200">
                <thead className="bg-gray-50">
                  <tr>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Student</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Job</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Status</th>
                    <th scope="col" className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">Action</th>
                  </tr>
                </thead>
                <tbody className="bg-white divide-y divide-gray-200">
                  {eligibleApplicants.map((app) => (
                    <tr key={app.application_id}>
                      <td className="px-6 py-4 whitespace-nowrap">
                        <div className="text-sm font-medium text-gray-900">{app.applicant_name || '—'}</div>
                        <div className="text-xs text-gray-500">{app.applicant_email}</div>
                      </td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500">{app.job_title || '—'}</td>
                      <td className="px-6 py-4 whitespace-nowrap text-sm text-gray-500 capitalize">{app.placement_status}</td>
                      <td className="px-6 py-4 whitespace-nowrap">
                        <button
                          onClick={() => setOfferModal(app)}
                          disabled={loadingIds.has(app.application_id)}
                          className="text-green-600 hover:text-green-900 text-sm font-medium min-h-[44px]"
                          data-testid={`make-offer-${app.application_id}`}
                        >
                          Make Offer
                        </button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        )}

        {/* Offer Modal */}
        {offerModal && (
          <div ref={offerModalRef} className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50" role="dialog" aria-modal="true" aria-label="Create offer">
            <OfferDetailsForm
              application={offerModal}
              onSave={handleCreateOffer}
              onCancel={() => setOfferModal(null)}
              loading={loadingIds.has(offerModal.application_id)}
            />
          </div>
        )}

        {/* View Offer Modal */}
        {viewOffer && (
          <div role="dialog" aria-modal="true">
            <OfferLetterView
              offer={viewOffer}
              isOpen={true}
              onClose={() => setViewOffer(null)}
            />
          </div>
        )}

        {/* Withdraw Offer Confirmation */}
        <ConfirmationDialog
          isOpen={!!confirmWithdraw}
          onClose={() => setConfirmWithdraw(null)}
          onConfirm={async () => {
            await handleWithdraw(confirmWithdraw.id);
            setConfirmWithdraw(null);
          }}
          title="Withdraw Offer"
          description="This will withdraw the offer letter from the student. This action cannot be undone."
          confirmText="Withdraw Offer"
          variant="danger"
          itemName={confirmWithdraw?.applicant?.full_name}
          loading={loadingIds.has(confirmWithdraw?.id)}
        />
      </div>
    </PlacementFeatureGate>
  );
}
