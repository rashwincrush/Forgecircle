import React from 'react';
import { Badge } from '../../../../components/ui/badge';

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

export default function StatusBadge({ status, className, fallback = '—' }) {
  const normalized = typeof status === 'string' ? status.toLowerCase() : 'default';
  const config = statusConfig[normalized] || { ...statusConfig.default, label: status || fallback };

  return (
    <Badge variant={config.variant} className={className}>
      {config.label}
    </Badge>
  );
}
