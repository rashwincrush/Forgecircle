/**
 * Canonical route builders for cross-feature navigation.
 *
 * Why: feature links are part of the product contract. Keeping query-string
 * names in one place prevents dead links and mismatched message/profile context
 * between Directory, Jobs, Mentorship, Events, and Notifications.
 */

const appendParams = (path, params = {}) => {
  const search = new URLSearchParams();

  Object.entries(params).forEach(([key, value]) => {
    if (value !== undefined && value !== null && value !== '') {
      search.set(key, String(value));
    }
  });

  const qs = search.toString();
  return qs ? `${path}?${qs}` : path;
};

export const buildMessagesPath = ({
  peer,
  thread,
  conversationId,
  source,
  relationshipId,
  requestId,
  job,
  event,
  tab,
} = {}) =>
  appendParams('/messages', {
    tab,
    peer,
    thread,
    conversationId,
    source,
    relationshipId,
    requestId,
    job,
    event,
  });

export const buildProfilePath = (userId) => `/profile/${encodeURIComponent(userId)}`;

export const buildDirectoryProfilePath = (userId) => `/directory/${encodeURIComponent(userId)}`;

export const buildCompanyPath = (companyOrUserId) => `/companies/${encodeURIComponent(companyOrUserId)}`;

export const buildJobPath = (jobId) => `/jobs/${encodeURIComponent(jobId)}`;

export const buildJobManagePath = (jobId) => `/jobs/${encodeURIComponent(jobId)}/manage`;

export const buildMentorshipPath = (params = {}) => appendParams('/mentorship', params);

export const buildMentorProfilePath = (mentorId) => `/mentorship/mentor/${encodeURIComponent(mentorId)}`;
