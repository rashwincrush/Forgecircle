import React, { useState } from 'react';
import PropTypes from 'prop-types';
import { supabase } from '../../utils/supabase';
import { toast } from 'react-hot-toast';
import logger from '../../utils/logger';
import { jobAnalytics } from '../../utils/jobAnalytics';
import { respondToPlacementOffer } from '../../api/placementApi';

/**
 * OfferLetterActions - Component with accept/decline buttons and confirmation modal
 *
 * Props:
 * - applicationId: UUID of the job application
 * - offerStatus: Current status of the offer (pending, viewed, accepted, declined)
 * - onRespond: Optional callback after successful response (status, message)
 * - disabled: Boolean to disable buttons (e.g., already responded)
 */
const OfferLetterActions = ({ applicationId, offerId, offerStatus, onRespond, disabled = false }) => {
  const [showConfirmModal, setShowConfirmModal] = useState(false);
  const [pendingAction, setPendingAction] = useState(null); // 'accept' or 'decline'
  const [loading, setLoading] = useState(false);

  const handleActionClick = (action) => {
    if (disabled) return;
    setPendingAction(action);
    setShowConfirmModal(true);
  };

  const handleConfirm = async () => {
    if (!pendingAction || !applicationId) return;

    try {
      setLoading(true);

      const response = pendingAction === 'accept' ? 'accepted' : 'declined';

      let data, error;
      if (offerId) {
        // eslint-disable-next-line no-console
        console.log('[RPC CALL]', 'respond_to_placement_offer', { p_offer_id: offerId, p_response: response });
        ({ data, error } = await respondToPlacementOffer(offerId, response));
      } else {
        const rpcPayload = { p_offer_id: applicationId, p_response: response };
        // eslint-disable-next-line no-console
        console.log('[RPC CALL]', 'respond_to_offer', rpcPayload);
        ({ data, error } = await supabase.rpc('respond_to_offer', rpcPayload));
      }

      // eslint-disable-next-line no-console
      console.log('[RPC RESULT]', 'respond_to_offer', { data, error });

      if (error) throw error;

      if (!data?.success) {
        throw new Error(data?.error || 'Failed to respond to offer');
      }

      toast.success(data.message || `Offer ${response} successfully`);
      jobAnalytics.offerResponded(null, applicationId, response);

      // Call callback if provided
      if (onRespond) {
        onRespond(response, data.message);
      }

      setShowConfirmModal(false);
      setPendingAction(null);
    } catch (err) {
      logger.error('Error responding to offer:', err);
      toast.error(err.message || 'Failed to respond to offer');
    } finally {
      setLoading(false);
    }
  };

  const handleCancel = () => {
    setShowConfirmModal(false);
    setPendingAction(null);
  };

  // If already responded, show status message instead of buttons
  if (offerStatus === 'accepted') {
    return (
      <div className="inline-flex items-center px-3 py-1.5 text-sm font-medium text-green-700 bg-green-50 border border-green-200 rounded-md">
        <svg className="w-4 h-4 mr-1.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M5 13l4 4L19 7" />
        </svg>
        Offer Accepted
      </div>
    );
  }

  if (offerStatus === 'declined') {
    return (
      <div className="inline-flex items-center px-3 py-1.5 text-sm font-medium text-gray-700 bg-gray-50 border border-gray-200 rounded-md">
        <svg className="w-4 h-4 mr-1.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M6 18L18 6M6 6l12 12" />
        </svg>
        Offer Declined
      </div>
    );
  }

  return (
    <>
      <div className="flex flex-wrap gap-2">
        <button
          onClick={() => handleActionClick('accept')}
          disabled={disabled || loading}
          className="inline-flex items-center px-3 py-1.5 text-sm font-medium text-white bg-green-600 rounded-md hover:bg-green-700 transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
        >
          {loading && pendingAction === 'accept' ? (
            <span className="animate-pulse">Processing...</span>
          ) : (
            <>
              <svg className="w-4 h-4 mr-1.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M5 13l4 4L19 7" />
              </svg>
              Accept Offer
            </>
          )}
        </button>
        <button
          onClick={() => handleActionClick('decline')}
          disabled={disabled || loading}
          className="inline-flex items-center px-3 py-1.5 text-sm font-medium text-gray-700 bg-white border border-gray-300 rounded-md hover:bg-gray-50 transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
        >
          {loading && pendingAction === 'decline' ? (
            <span className="animate-pulse">Processing...</span>
          ) : (
            <>
              Decline
            </>
          )}
        </button>
      </div>

      {/* Confirmation Modal */}
      {showConfirmModal && (
        <div className="fixed inset-0 z-50 overflow-y-auto">
          <div className="flex items-center justify-center min-h-screen px-4 pt-4 pb-20 text-center sm:block sm:p-0">
            {/* Background overlay */}
            <div
              className="fixed inset-0 bg-gray-500 bg-opacity-75 transition-opacity"
              onClick={handleCancel}
              aria-hidden="true"
            />

            {/* Modal panel */}
            <div className="relative inline-block align-bottom bg-white rounded-lg text-left overflow-hidden shadow-xl transform transition-all sm:my-8 sm:align-middle sm:max-w-lg sm:w-full">
              <div className="bg-white px-4 pt-5 pb-4 sm:p-6 sm:pb-4">
                <div className="sm:flex sm:items-start">
                  <div className={`mx-auto flex-shrink-0 flex items-center justify-center h-12 w-12 rounded-full ${
                    pendingAction === 'accept' ? 'bg-green-100' : 'bg-red-100'
                  } sm:mx-0 sm:h-10 sm:w-10`}>
                    {pendingAction === 'accept' ? (
                      <svg className="h-6 w-6 text-green-600" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                        <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M5 13l4 4L19 7" />
                      </svg>
                    ) : (
                      <svg className="h-6 w-6 text-red-600" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                        <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M6 18L18 6M6 6l12 12" />
                      </svg>
                    )}
                  </div>
                  <div className="mt-3 text-center sm:mt-0 sm:ml-4 sm:text-left">
                    <h3 className="text-lg leading-6 font-medium text-gray-900">
                      {pendingAction === 'accept' ? 'Accept Offer?' : 'Decline Offer?'}
                    </h3>
                    <div className="mt-2">
                      <p className="text-sm text-gray-500">
                        {pendingAction === 'accept'
                          ? 'Are you sure you want to accept this job offer? This action will update your application status to "hired" and notify the employer.'
                          : 'Are you sure you want to decline this job offer? This action will update your application status to "withdrawn" and notify the employer. This action cannot be undone.'}
                      </p>
                    </div>
                  </div>
                </div>
              </div>
              <div className="bg-gray-50 px-4 py-3 sm:px-6 sm:flex sm:flex-row-reverse">
                <button
                  type="button"
                  onClick={handleConfirm}
                  disabled={loading}
                  className={`w-full inline-flex justify-center rounded-md border border-transparent shadow-sm px-4 py-2 text-base font-medium text-white focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 sm:ml-3 sm:w-auto sm:text-sm ${
                    pendingAction === 'accept'
                      ? 'bg-green-600 hover:bg-green-700'
                      : 'bg-red-600 hover:bg-red-700'
                  } disabled:opacity-50 disabled:cursor-not-allowed`}
                >
                  {loading ? 'Processing...' : (pendingAction === 'accept' ? 'Yes, Accept' : 'Yes, Decline')}
                </button>
                <button
                  type="button"
                  onClick={handleCancel}
                  disabled={loading}
                  className="mt-3 w-full inline-flex justify-center rounded-md border border-gray-300 shadow-sm px-4 py-2 bg-white text-base font-medium text-gray-700 hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 sm:mt-0 sm:ml-3 sm:w-auto sm:text-sm disabled:opacity-50 disabled:cursor-not-allowed"
                >
                  Cancel
                </button>
              </div>
            </div>
          </div>
        </div>
      )}
    </>
  );
};

OfferLetterActions.propTypes = {
  applicationId: PropTypes.string.isRequired,
  offerId: PropTypes.string,
  offerStatus: PropTypes.string.isRequired,
  onRespond: PropTypes.func,
  disabled: PropTypes.bool,
};

export default OfferLetterActions;
