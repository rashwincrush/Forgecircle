// Re-export from TypeScript source for JS consumers
// TODO: Migrate all JS consumers to import from .ts directly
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
