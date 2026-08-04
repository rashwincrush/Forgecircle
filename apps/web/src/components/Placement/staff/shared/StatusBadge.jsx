import React from 'react';

const statusConfig = {
  // Drive statuses
  draft: { variant: 'secondary', label: 'Draft' },
  open: { variant: 'success', label: 'Open' },
  closed: { variant: 'default', label: 'Closed' },
  cancelled: { variant: 'destructive', label: 'Cancelled' },
  published: { variant: 'success', label: 'Published' },

  // Job statuses
  active: { variant: 'success', label: 'Active' },
  inactive: { variant: 'secondary', label: 'Inactive' },
  archived: { variant: 'destructive', label: 'Archived' },

  // Verification statuses
  verified: { variant: 'success', label: 'Verified' },
  pending: { variant: 'warning', label: 'Pending' },
  rejected: { variant: 'destructive', label: 'Rejected' },

  // Relationship statuses
  prospect: { variant: 'secondary', label: 'Prospect' },
  customer: { variant: 'success', label: 'Customer' },
  partner: { variant: 'success', label: 'Partner' },
  inactive_relationship: { variant: 'secondary', label: 'Inactive' },
  blocked: { variant: 'destructive', label: 'Blocked' },

  // Approval statuses
  approved: { variant: 'success', label: 'Approved' },

  // Offer statuses
  sent: { variant: 'default', label: 'Sent' },
  viewed: { variant: 'secondary', label: 'Viewed' },
  accepted: { variant: 'success', label: 'Accepted' },
  declined: { variant: 'destructive', label: 'Declined' },
  withdrawn: { variant: 'destructive', label: 'Withdrawn' },
  expired: { variant: 'warning', label: 'Expired' },

  // Referral statuses
  hired: { variant: 'success', label: 'Hired' },
  offered: { variant: 'default', label: 'Offered' },
  applied: { variant: 'secondary', label: 'Applied' },

  // Application pipeline statuses
  pending_review: { variant: 'warning', label: 'Pending Review' },
  shortlisted: { variant: 'default', label: 'Shortlisted' },
  interview_scheduled: { variant: 'default', label: 'Interview Scheduled' },
  interview_completed: { variant: 'secondary', label: 'Interview Completed' },
  offer_extended: { variant: 'success', label: 'Offer Extended' },
  not_placed: { variant: 'destructive', label: 'Not Placed' },
  placed: { variant: 'success', label: 'Placed' },

  // Default
  default: { variant: 'secondary', label: 'Unknown' },
};

const variantClasses = {
  default: 'bg-slate-100 text-slate-700 border-slate-200',
  secondary: 'bg-slate-100 text-slate-600 border-slate-200',
  success: 'bg-green-100 text-green-700 border-green-200',
  warning: 'bg-slate-100 text-slate-700 border-slate-200',
  destructive: 'bg-red-100 text-red-700 border-red-200',
};

export default function StatusBadge({ status, className, fallback = '—' }) {
  const normalized = typeof status === 'string' ? status.toLowerCase() : 'default';
  const config = statusConfig[normalized] || { ...statusConfig.default, label: status || fallback };
  const variantClass = variantClasses[config.variant] || variantClasses.default;

  return (
    <span
      className={`inline-flex items-center rounded-full border px-2.5 py-0.5 text-xs font-medium ${variantClass} ${className || ''}`}
    >
      {config.label}
    </span>
  );
}
