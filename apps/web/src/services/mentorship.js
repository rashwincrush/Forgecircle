// Re-export from TypeScript source for JS consumers
// NOTE: Future migration path — JS consumers should import from .ts directly
export {
  mapMentorshipError,
  createMentorshipRequest,
  acceptMentorshipRequest,
  rejectMentorshipRequest,
  cancelMentorshipRequest,
  cancelMentorshipSession,
  toggleMentorAvailability,
  adminForceMentorUnavailable,
} from './mentorship.ts';
