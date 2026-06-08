import React, { useState } from 'react';
import { supabase } from '../../utils/supabase';
import { toast } from 'react-hot-toast';

const ApplicationWithdraw = ({ applicationId, jobTitle, onWithdraw }) => {
  const [isOpen, setIsOpen] = useState(false);
  const [reason, setReason] = useState('');
  const [isWithdrawing, setIsWithdrawing] = useState(false);

  const handleWithdraw = async () => {
    if (!applicationId) return;

    try {
      setIsWithdrawing(true);

      const { data, error } = await supabase.rpc('withdraw_application', {
        p_application_id: applicationId,
        p_reason: reason.trim() || null,
      });

      if (error) throw error;

      if (data?.success) {
        toast.success('Application withdrawn successfully');
        setIsOpen(false);
        setReason('');
        
        // Callback to refresh parent state
        if (onWithdraw) {
          onWithdraw(applicationId);
        }
      } else {
        throw new Error(data?.message || 'Failed to withdraw application');
      }
    } catch (err) {
      toast.error(err.message || 'Failed to withdraw application. Please try again.');
    } finally {
      setIsWithdrawing(false);
    }
  };

  const handleCancel = () => {
    setIsOpen(false);
    setReason('');
  };

  return (
    <>
      <button
        onClick={() => setIsOpen(true)}
        className="text-sm text-red-600 hover:text-red-700 font-medium hover:underline"
      >
        Withdraw Application
      </button>

      {isOpen && (
        <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50 p-4">
          <div className="bg-white rounded-lg shadow-xl max-w-md w-full p-6">
            <h3 className="text-lg font-semibold text-gray-900 mb-2">
              Withdraw Application
            </h3>
            <p className="text-sm text-gray-600 mb-4">
              Are you sure you want to withdraw your application for <strong>{jobTitle || 'this position'}</strong>? 
              This action cannot be undone.
            </p>

            <div className="mb-4">
              <label htmlFor="withdraw-reason" className="block text-sm font-medium text-gray-700 mb-1">
                Reason (optional)
              </label>
              <textarea
                id="withdraw-reason"
                value={reason}
                onChange={(e) => setReason(e.target.value)}
                placeholder="Why are you withdrawing? (optional)"
                rows={3}
                className="w-full px-3 py-2 border border-gray-300 rounded-md shadow-sm focus:outline-none focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500 text-sm"
                maxLength={500}
              />
              <p className="text-xs text-gray-500 mt-1">
                {reason.length}/500 characters
              </p>
            </div>

            <div className="flex justify-end gap-3">
              <button
                onClick={handleCancel}
                disabled={isWithdrawing}
                className="px-4 py-2 text-sm font-medium text-gray-700 bg-white border border-gray-300 rounded-md hover:bg-gray-50 disabled:opacity-50 disabled:cursor-not-allowed transition-colors"
              >
                Cancel
              </button>
              <button
                onClick={handleWithdraw}
                disabled={isWithdrawing}
                className="px-4 py-2 text-sm font-medium text-white bg-red-600 rounded-md hover:bg-red-700 disabled:opacity-50 disabled:cursor-not-allowed transition-colors"
              >
                {isWithdrawing ? 'Withdrawing...' : 'Confirm Withdraw'}
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
};

export default ApplicationWithdraw;
