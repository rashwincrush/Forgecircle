import React, { useState, useEffect, useRef } from 'react';
import { FlagIcon } from '@heroicons/react/24/outline';
import { createReport, VALID_REASONS } from '../../api/reports';
import { useAuth } from '../../contexts/AuthContext';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import toast from 'react-hot-toast';

/**
 * ReportModal - Unified report modal for DM messages, group posts, and user profiles.
 *
 * @param {Object} props
 * @param {boolean} props.isOpen
 * @param {Function} props.onClose
 * @param {string} props.source — 'dm' | 'group_post' | 'profile'
 * @param {string} props.targetUserId — UUID of the user being reported
 * @param {string} [props.dmMessageId] — required if source='dm'
 * @param {string} [props.groupPostId] — required if source='group_post'
 * @param {string} [props.groupId] — required if source='group_post'
 * @param {string} [props.targetUserName] — for display purposes
 */
const ReportModal = ({
  isOpen,
  onClose,
  source,
  targetUserId,
  dmMessageId = null,
  groupPostId = null,
  groupId = null,
  targetUserName = '',
}) => {
  const { isFullyApproved, isBlocked, isWarned } = useAuth();
  const contentReportsEnabled = useFeatureFlag('content_reports_enabled');
  const [reason, setReason] = useState('');
  const [details, setDetails] = useState('');
  const [submitting, setSubmitting] = useState(false);
  const modalRef = useRef(null);

  useEffect(() => {
    if (isOpen) {
      setReason('');
      setDetails('');
    }
  }, [isOpen]);

  useEffect(() => {
    if (!isOpen) return;
    const handleEsc = (e) => { if (e.key === 'Escape') onClose(); };
    document.addEventListener('keydown', handleEsc);
    return () => document.removeEventListener('keydown', handleEsc);
  }, [isOpen, onClose]);

  if (!isOpen || !contentReportsEnabled) return null;

  const canReport = isFullyApproved && !isBlocked && !isWarned;

  const handleSubmit = async () => {
    if (!reason) {
      toast.error('Please select a reason');
      return;
    }
    if (!canReport) {
      toast.error('You cannot report content at this time');
      return;
    }

    setSubmitting(true);
    try {
      await createReport({
        source,
        targetUserId,
        reason,
        details: details.trim() || null,
        dmMessageId,
        groupPostId,
        groupId,
      });
      toast.success('Report submitted. Thank you for helping keep our community safe.');
      onClose();
    } catch (err) {
      const msg = String(err.message || '').toLowerCase();
      if (msg.includes('already reported')) {
        toast.error('You have already reported this content.');
      } else if (msg.includes('warned')) {
        toast.error('Your account is currently warned and cannot report content.');
      } else if (msg.includes('blocked')) {
        toast.error('Your account is blocked and cannot report content.');
      } else {
        toast.error('Failed to submit report. Please try again.');
      }
    } finally {
      setSubmitting(false);
    }
  };

  const sourceLabel = source === 'dm' ? 'message' : source === 'group_post' ? 'post' : 'user';

  return (
    <div
      className="fixed inset-0 bg-black bg-opacity-50 z-50 flex items-center justify-center p-4"
      onClick={onClose}
      role="presentation"
    >
      <div
        ref={modalRef}
        className="bg-white rounded-xl shadow-2xl p-6 max-w-md w-full"
        role="dialog"
        aria-modal="true"
        aria-labelledby="report-modal-title"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-center gap-3 mb-5">
          <div className="p-2.5 bg-red-100 rounded-full">
            <FlagIcon className="w-5 h-5 text-red-600" />
          </div>
          <div>
            <h3 id="report-modal-title" className="text-base font-semibold text-gray-900">
              Report {sourceLabel === 'user' ? 'User' : `This ${sourceLabel}`}
            </h3>
            <p className="text-xs text-gray-500">Help keep this community safe and respectful</p>
          </div>
        </div>

        {targetUserName && (
          <p className="text-sm text-gray-600 mb-3">
            Reporting: <span className="font-medium">{targetUserName}</span>
          </p>
        )}

        <p className="text-sm font-medium text-gray-700 mb-3">What's the issue?</p>
        <div className="space-y-2 mb-4">
          {VALID_REASONS.map((r) => (
            <button
              key={r}
              onClick={() => setReason(r)}
              className={`w-full text-left px-4 py-3 rounded-lg border transition-colors ${
                reason === r
                  ? 'border-red-400 bg-red-50 text-red-800'
                  : 'border-gray-200 hover:border-gray-300 hover:bg-gray-50 text-gray-700'
              }`}
            >
              <p className="text-sm font-medium">{r}</p>
            </button>
          ))}
        </div>

        {reason && (
          <div className="mb-4">
            <label htmlFor="report-details" className="block text-sm font-medium text-gray-700 mb-1.5">
              Additional details <span className="text-gray-400 font-normal">(optional)</span>
            </label>
            <textarea
              id="report-details"
              value={details}
              onChange={(e) => setDetails(e.target.value)}
              placeholder="Provide any additional context..."
              className="w-full px-3 py-2 border border-gray-300 rounded-lg text-sm placeholder:text-gray-400 focus:outline-none focus:ring-2 focus:ring-red-500 focus:border-red-500"
              rows={3}
              maxLength={2000}
            />
            <p className="text-xs text-gray-400 mt-1">{details.length}/2000</p>
          </div>
        )}

        <div className="flex gap-3 justify-end">
          <button
            onClick={onClose}
            className="px-4 py-2.5 bg-gray-200 text-gray-700 rounded-lg font-medium hover:bg-gray-300 focus:outline-none focus:ring-2 focus:ring-gray-400 focus:ring-offset-2 min-h-[44px]"
          >
            Cancel
          </button>
          <button
            onClick={handleSubmit}
            disabled={!reason || submitting || !canReport}
            className="px-4 py-2.5 bg-red-600 text-white rounded-lg font-medium hover:bg-red-700 disabled:opacity-50 disabled:cursor-not-allowed focus:outline-none focus:ring-2 focus:ring-red-500 focus:ring-offset-2 min-h-[44px]"
          >
            {submitting ? 'Submitting...' : 'Submit Report'}
          </button>
        </div>
      </div>
    </div>
  );
};

export default ReportModal;
