import React, { useState, useEffect, useCallback } from 'react';
import PropTypes from 'prop-types';
import { supabase } from '../../utils/supabase';
import { toast } from 'react-hot-toast';
import logger from '../../utils/logger';

/**
 * OfferLetterView - Modal component to display offer letter PDF
 *
 * Props:
 * - offer: Object containing offer letter data (file_path, file_name, notes, status, etc.)
 * - isOpen: Boolean to control modal visibility
 * - onClose: Function to close the modal
 * - onViewed: Optional callback when offer is marked as viewed
 */
const OfferLetterView = ({ offer, isOpen, onClose, onViewed }) => {
  const [signedUrl, setSignedUrl] = useState(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);

  const fetchSignedUrl = useCallback(async () => {
    if (!offer?.file_path) return;

    try {
      setLoading(true);
      setError(null);

      // eslint-disable-next-line no-console
      console.log('[RPC CALL]', 'get_offer_letter_signed_url', { p_file_path: offer.file_path });
      const { data, error } = await supabase.rpc('get_offer_letter_signed_url', {
        p_file_path: offer.file_path
      });
      // eslint-disable-next-line no-console
      console.log('[RPC RESULT]', 'get_offer_letter_signed_url', { data, error });

      if (error) throw error;

      if (data?.success && data?.signedUrl) {
        setSignedUrl(data.signedUrl);

        // Mark as viewed if callback provided
        if (onViewed && offer.status === 'pending') {
          onViewed();
        }
      } else {
        throw new Error(data?.error || 'Failed to generate signed URL');
      }
    } catch (err) {
      logger.error('Error generating signed URL for offer letter:', err);
      setError(err.message || 'Could not load offer letter');
      toast.error('Could not load offer letter. Please try again.');
    } finally {
      setLoading(false);
    }
  }, [offer?.file_path, offer?.status, onViewed]);

  useEffect(() => {
    if (isOpen && offer?.file_path) {
      fetchSignedUrl();
    }
  }, [isOpen, offer, fetchSignedUrl]);

  if (!isOpen) return null;

  return (
    <div className="fixed inset-0 z-50 overflow-y-auto">
      <div className="flex items-center justify-center min-h-screen px-4 pt-4 pb-20 text-center sm:block sm:p-0">
        {/* Background overlay */}
        <div
          className="fixed inset-0 bg-gray-500 bg-opacity-75 transition-opacity"
          onClick={onClose}
          aria-hidden="true"
        />

        {/* Modal panel */}
        <div className="relative inline-block align-bottom bg-white rounded-lg text-left overflow-hidden shadow-xl transform transition-all sm:my-8 sm:align-middle sm:max-w-4xl sm:w-full">
          {/* Modal header */}
          <div className="bg-gray-50 px-4 py-3 sm:px-6 flex justify-between items-center border-b border-gray-200">
            <div>
              <h3 className="text-lg leading-6 font-medium text-gray-900">
                Offer Letter
              </h3>
              {offer?.file_name && (
                <p className="mt-1 text-sm text-gray-500">{offer.file_name}</p>
              )}
            </div>
            <button
              type="button"
              onClick={onClose}
              className="bg-white rounded-md text-gray-400 hover:text-gray-500 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500"
            >
              <span className="sr-only">Close</span>
              <svg className="h-6 w-6" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M6 18L18 6M6 6l12 12" />
              </svg>
            </button>
          </div>

          {/* Modal body */}
          <div className="px-4 py-5 sm:p-6">
            {offer?.notes && (
              <div className="mb-4 p-3 bg-purple-50 border border-purple-200 rounded-lg">
                <p className="text-sm text-purple-800">
                  <span className="font-semibold">Note from employer:</span> {offer.notes}
                </p>
              </div>
            )}

            {loading && (
              <div className="flex items-center justify-center py-12">
                <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-600"></div>
                <span className="ml-3 text-gray-600">Loading offer letter...</span>
              </div>
            )}

            {error && (
              <div className="flex items-center justify-center py-12">
                <div className="text-center">
                  <svg className="mx-auto h-12 w-12 text-red-400" fill="none" viewBox="0 0 24 24" stroke="currentColor">
                    <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z" />
                  </svg>
                  <h3 className="mt-2 text-sm font-medium text-gray-900">Error loading offer letter</h3>
                  <p className="mt-1 text-sm text-gray-500">{error}</p>
                  <button
                    onClick={fetchSignedUrl}
                    className="mt-4 inline-flex items-center px-3 py-2 border border-gray-300 shadow-sm text-sm leading-4 font-medium rounded-md text-gray-700 bg-white hover:bg-gray-50"
                  >
                    Try again
                  </button>
                </div>
              </div>
            )}

            {signedUrl && !loading && !error && (
              <div className="w-full" style={{ height: '600px' }}>
                <iframe
                  src={signedUrl}
                  className="w-full h-full border border-gray-300 rounded"
                  title="Offer Letter PDF"
                  aria-label="Offer Letter PDF Viewer"
                />
              </div>
            )}
          </div>

          {/* Modal footer */}
          <div className="bg-gray-50 px-4 py-3 sm:px-6 sm:flex sm:flex-row-reverse border-t border-gray-200">
            <button
              type="button"
              onClick={onClose}
              className="w-full inline-flex justify-center rounded-md border border-gray-300 shadow-sm px-4 py-2 bg-white text-base font-medium text-gray-700 hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 sm:ml-3 sm:w-auto sm:text-sm"
            >
              Close
            </button>
            {signedUrl && (
              <a
                href={signedUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="mt-3 w-full inline-flex justify-center rounded-md border border-transparent shadow-sm px-4 py-2 bg-blue-600 text-base font-medium text-white hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 sm:mt-0 sm:ml-3 sm:w-auto sm:text-sm"
              >
                Open in new tab
              </a>
            )}
          </div>
        </div>
      </div>
    </div>
  );
};

OfferLetterView.propTypes = {
  offer: PropTypes.shape({
    id: PropTypes.string,
    file_path: PropTypes.string,
    file_name: PropTypes.string,
    notes: PropTypes.string,
    status: PropTypes.string,
    created_at: PropTypes.string,
  }).isRequired,
  isOpen: PropTypes.bool.isRequired,
  onClose: PropTypes.func.isRequired,
  onViewed: PropTypes.func,
};

export default OfferLetterView;
