// frontend/src/types/mentorship.ts
// Canonical TypeScript types for the Mentorship module

export type MentorshipRequestStatus =
  | 'pending'
  | 'accepted'
  | 'rejected'
  | 'cancelled_by_user'
  | 'cancelled_by_system';

export type MentorshipRelationshipStatus = 'active' | 'completed' | 'terminated';

export type MentorshipSessionStatus = 'scheduled' | 'completed' | 'cancelled';

export type MentorStatus = 'pending' | 'approved' | 'rejected';

export type MenteeStatus = 'pending' | 'approved' | 'rejected';

export interface MentorshipRequest {
  id: string;
  mentee_id: string;
  mentor_id: string;
  status: MentorshipRequestStatus;
  message: string | null;
  goals: string | null;
  rejection_reason: string | null;
  created_at: string;
  responded_at: string | null;
  relationship_id: string | null;
}

export interface MentorshipRelationship {
  id: string;
  mentee_id: string;
  mentor_id: string;
  status: MentorshipRelationshipStatus;
  started_at: string;
  ended_at: string | null;
  end_reason: string | null;
  created_at: string;
}

export interface MentorshipSession {
  id: string;
  mentorship_request_id: string;
  mentor_id: string;
  mentee_id: string;
  scheduled_start_time: string;
  scheduled_end_time: string;
  video_meeting_link: string | null;
  session_status: MentorshipSessionStatus;
  session_notes: string | null;
  mentee_feedback: string | null;
  mentee_rating: number | null;
  created_at: string;
}

export interface MentorProfile {
  id: string;
  user_id: string;
  status: MentorStatus;
  expertise: string[];
  mentoring_experience_years: number | null;
  max_mentees: number | null;
  mentoring_capacity_hours_per_month: number | null;
  mentoring_preferences: Record<string, unknown> | null;
  mentoring_statement: string | null;
  mentoring_experience_description: string | null;
  is_available_for_mentorship: boolean;
  created_at: string;
  updated_at: string;
}

export interface MenteeProfile {
  id: string;
  user_id: string;
  status: MenteeStatus;
  goals: string | null;
  interests: string[] | null;
  created_at: string;
  updated_at: string;
}

export interface MentorshipAuditEntry {
  id: string;
  actor_id: string | null;
  actor_role: string | null;
  entity_type: string;
  entity_id: string;
  action: string;
  old_status: string | null;
  new_status: string | null;
  reason: string | null;
  metadata: Record<string, unknown> | null;
  created_at: string;
}

export interface MentorshipExport {
  user_id: string;
  exported_at: string;
  requests_sent: MentorshipRequest[];
  requests_received: MentorshipRequest[];
  relationships: MentorshipRelationship[];
  sessions: MentorshipSession[];
  audit_trail: MentorshipAuditEntry[];
}

export interface MentorshipRateLimit {
  user_id: string;
  request_count: number;
  window_start: string;
  created_at: string;
  updated_at: string;
}
