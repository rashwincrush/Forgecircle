import { BellIcon, UserGroupIcon, EnvelopeIcon, CalendarIcon, BriefcaseIcon, ClipboardDocumentCheckIcon, AcademicCapIcon, UsersIcon, ExclamationTriangleIcon, UserIcon, CheckCircleIcon, ClockIcon, DocumentTextIcon } from '@heroicons/react/24/outline';

export const iconForType = (type: string, metadata?: Record<string, any>) => {
  switch (type) {
    case 'system':
      if (metadata && metadata.original_type === 'profile') return UserIcon;
      return BellIcon;
    case 'connection':
    case 'connection_request':
    case 'connection_accepted':
      return UserGroupIcon;
    case 'message':
    case 'new_message':
      return EnvelopeIcon;
    case 'event':
    case 'event_created':
    case 'event_published':
    case 'event_updated':
    case 'event_reminder':
      return CalendarIcon;
    case 'job':
    case 'job_posted':
    case 'job_approved':
    case 'job_applied':
    case 'job_application':
    case 'job_application_status_change':
    case 'job_delete_request':
    case 'job_approval':
    case 'offer_letter_received':
    case 'offer_withdrawn':
    case 'job_offer_response':
    case 'resume':
      return BriefcaseIcon;
    case 'application':
    case 'application_status':
    case 'application_withdrawn':
      return ClipboardDocumentCheckIcon;
    case 'mentorship':
    case 'mentorship_request':
    case 'mentorship_accepted':
    case 'mentorship_request_accepted':
    case 'mentorship_request_rejected':
    case 'mentorship_request_expired':
    case 'mentorship_request_created':
    case 'mentorship_request_confirmation':
    case 'mentorship_request_cancelled_by_user':
    case 'mentorship_relationship_started':
    case 'mentorship_relationship_completed':
    case 'mentorship_relationship_terminated':
    case 'mentorship_capacity_full':
      return AcademicCapIcon;
    case 'group':
    case 'group_join_request':
    case 'group_join_approved':
    case 'group_join_rejected':
    case 'group_invite_received':
    case 'group_invite_accepted':
      return UsersIcon;
    case 'group_membership_approved':
    case 'group_approved':
    case 'content_approved':
    case 'profile_approved':
    case 'mentor_approved':
      return CheckCircleIcon;
    case 'group_membership_rejected':
    case 'group_admin_risk':
    case 'group_rejected':
    case 'group_deleted':
    case 'alert':
    case 'content_rejected':
    case 'profile_rejected':
    case 'mentor_rejected':
      return ExclamationTriangleIcon;
    default:
      return BellIcon;
  }
};
