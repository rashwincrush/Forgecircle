import React from 'react';
import { Link } from 'react-router-dom';
import {
  CheckCircleIcon,
  ExclamationCircleIcon,
  ClockIcon,
  ArrowRightIcon,
} from '@heroicons/react/24/outline';

/**
 * ApprovalStatusWidget — Shows pending students and alumni exactly what's blocking
 * their approval and what they need to do.
 *
 * Requirements for student approval (mirrors useApproval.js):
 *   - degree_code (FK to degrees table)
 *   - department_id (FK to departments table)
 *   - expected_graduation_year (for student role)
 *
 * Requirements for alumni approval (mirrors useApproval.js):
 *   - degree_code (FK to degrees table)
 *   - department_id (FK to departments table)
 *   - graduation_year OR expected_graduation_year (for alumni role)
 *
 * Props:
 *   - profile: user profile object from AuthContext
 *   - approvalStatus: 'pending' | 'approved' | 'rejected' | null
 */
export default function ApprovalStatusWidget({ profile, approvalStatus }) {
  if (!profile) return null;

  // Show for pending students and alumni
  const role = String(profile?.role || '').toLowerCase();
  if (role !== 'student' && role !== 'alumni') return null;
  if (approvalStatus === 'approved') return null;

  // Build requirements checklist — alumni uses graduation_year, student uses expected_graduation_year
  const isAlumni = role === 'alumni';
  const requirements = [
    {
      key: 'degree_code',
      label: 'Degree Program selected',
      met: Boolean(profile?.degree_code),
      fixLink: '/profile',
      fixLabel: 'Select your degree',
    },
    {
      key: 'department_id',
      label: 'Department selected',
      met: Boolean(profile?.department_id),
      fixLink: '/profile',
      fixLabel: 'Select your department',
    },
    isAlumni
      ? {
          key: 'graduation_year',
          label: 'Graduation Year entered',
          met: Boolean(profile?.graduation_year) || Boolean(profile?.expected_graduation_year),
          fixLink: '/profile',
          fixLabel: 'Add graduation year',
        }
      : {
          key: 'expected_graduation_year',
          label: 'Expected Graduation Year entered',
          met: Boolean(profile?.expected_graduation_year),
          fixLink: '/profile',
          fixLabel: 'Add graduation year',
        },
  ];

  const metCount = requirements.filter((r) => r.met).length;
  const totalCount = requirements.length;
  const allMet = metCount === totalCount;
  const isRejected = approvalStatus === 'rejected';

  // If all requirements are met but still pending, show "under review" state
  if (allMet && !isRejected) {
    return (
      <div
        className="mb-6 rounded-xl border p-5"
        style={{
          borderColor: 'var(--fc-primary-soft)',
          background: 'var(--fc-primary-soft)',
        }}
        role="status"
        aria-live="polite"
        data-testid="approval-status-widget-review"
      >
        <div className="flex items-start gap-3">
          <ClockIcon className="h-6 w-6 flex-shrink-0 text-blue-600" aria-hidden="true" />
          <div className="flex-1">
            <h3 className="text-sm font-semibold text-gray-900">
              Profile Complete — Under Admin Review
            </h3>
            <p className="mt-1 text-sm text-gray-600">
              All requirements are met. An administrator will review and approve your account shortly.
              {isAlumni
                ? " You'll be able to post jobs, apply for jobs, join mentorship, and access placement drives once approved."
                : " You'll be able to apply for jobs, join mentorship, and access placement drives once approved."}
            </p>
            <div className="mt-3 flex items-center gap-2">
              <div className="flex-1 h-2 bg-gray-200 rounded-full overflow-hidden">
                <div className="h-full bg-blue-600 rounded-full" style={{ width: '100%' }} />
              </div>
              <span className="text-xs font-medium text-gray-600">{totalCount}/{totalCount}</span>
            </div>
          </div>
        </div>
      </div>
    );
  }

  // Rejected state
  if (isRejected) {
    return (
      <div
        className="mb-6 rounded-xl border border-red-200 bg-red-50 p-5"
        role="alert"
        data-testid="approval-status-widget-rejected"
      >
        <div className="flex items-start gap-3">
          <ExclamationCircleIcon className="h-6 w-6 flex-shrink-0 text-red-600" aria-hidden="true" />
          <div className="flex-1">
            <h3 className="text-sm font-semibold text-red-900">
              Account Not Approved
            </h3>
            <p className="mt-1 text-sm text-red-700">
              Your {isAlumni ? 'alumni' : 'student'} account was not approved. Please contact your institution's administrator
              for more information or to appeal this decision.
            </p>
            <Link
              to="/contact"
              className="mt-3 inline-flex items-center gap-1 text-sm font-medium text-red-700 hover:text-red-800"
            >
              Contact Support
              <ArrowRightIcon className="h-4 w-4" aria-hidden="true" />
            </Link>
          </div>
        </div>
      </div>
    );
  }

  // Pending with missing requirements
  return (
    <div
      className="mb-6 rounded-xl border border-amber-200 bg-amber-50 p-5"
      role="status"
      aria-live="polite"
      data-testid="approval-status-widget-pending"
    >
      <div className="flex items-start gap-3">
        <ExclamationCircleIcon className="h-6 w-6 flex-shrink-0 text-amber-600" aria-hidden="true" />
        <div className="flex-1">
          <h3 className="text-sm font-semibold text-amber-900">
            Complete Your Profile for Approval
          </h3>
          <p className="mt-1 text-sm text-amber-700">
            Your account is pending approval. The following items must be completed before
            an administrator can approve your {isAlumni ? 'alumni' : 'student'} account:
          </p>

          {/* Requirements checklist */}
          <ul className="mt-3 space-y-2">
            {requirements.map((req) => (
              <li key={req.key} className="flex items-center gap-2 text-sm">
                {req.met ? (
                  <CheckCircleIcon className="h-5 w-5 text-green-600 flex-shrink-0" aria-hidden="true" />
                ) : (
                  <ExclamationCircleIcon className="h-5 w-5 text-amber-600 flex-shrink-0" aria-hidden="true" />
                )}
                <span className={req.met ? 'text-gray-600 line-through' : 'text-amber-900 font-medium'}>
                  {req.label}
                </span>
                {!req.met && (
                  <Link
                    to={req.fixLink}
                    className="ml-auto inline-flex items-center gap-1 text-xs font-medium text-amber-700 hover:text-amber-800"
                  >
                    {req.fixLabel}
                    <ArrowRightIcon className="h-3 w-3" aria-hidden="true" />
                  </Link>
                )}
              </li>
            ))}
          </ul>

          {/* Progress bar */}
          <div className="mt-4 flex items-center gap-2">
            <div className="flex-1 h-2 bg-amber-200 rounded-full overflow-hidden">
              <div
                className="h-full bg-amber-600 rounded-full transition-all duration-300"
                style={{ width: `${(metCount / totalCount) * 100}%` }}
              />
            </div>
            <span className="text-xs font-medium text-amber-700">
              {metCount}/{totalCount} completed
            </span>
          </div>

          {/* What's locked notice */}
          <div className="mt-4 rounded-lg bg-amber-100/60 px-3 py-2">
            <p className="text-xs text-amber-800">
              <strong>While pending:</strong> You can browse jobs, events, and the alumni directory,
              but cannot apply for jobs, post jobs, send mentorship requests, join groups, or access placement drives.
            </p>
          </div>

          <Link
            to="/profile"
            className="mt-3 inline-flex items-center gap-1 text-sm font-medium text-amber-700 hover:text-amber-800"
          >
            Go to Profile to complete
            <ArrowRightIcon className="h-4 w-4" aria-hidden="true" />
          </Link>
        </div>
      </div>
    </div>
  );
}
