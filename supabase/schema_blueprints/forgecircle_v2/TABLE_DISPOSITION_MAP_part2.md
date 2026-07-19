# ForgeCircle V2 Table Disposition Map - part2

## Events

| Current table | V2 disposition | V2 target / note | Rationale |
|---|---|---|---|
| event_attendees | merge | event_rsvps | Tracks user RSVPs for events (duplicate of event_rsvps); merge into event_rsvps. |
| event_feedback | migrate | event_feedback | Event feedback; V2 events. |
| event_groups | migrate | event_groups | Event-to-group links; V2 events/community. |
| event_payment_records | migrate | event_payment_records | Event payment records; V2 events. |
| event_payment_settings | migrate | event_payment_settings | Event payment settings; V2 events. |
| event_rsvps | migrate | event_rsvps | Event RSVPs; V2 events Tier 2 child. |
| events | migrate | events | Events root table; V2 events Tier 1. |

## Jobs/Placements

| Current table | V2 disposition | V2 target / note | Rationale |
|---|---|---|---|
| companies | migrate | companies | Company directory; Tier 1 root for jobs/placements. |
| company_team_members | migrate | company_team_members | Company team membership; jobs/placements domain. |
| employer_pipeline_stages | migrate | employer_pipeline_stages | Custom pipeline stages per company; jobs/placements. |
| job_alert_matches | migrate | job_alert_matches | Job alert matching results; V2 jobs. |
| job_alerts | migrate | job_alerts | User job alerts; V2 jobs. |
| job_applications | migrate | job_applications | Job applications; V2 jobs Tier 2. |
| job_bookmarks | migrate | job_bookmarks | User job bookmarks; V2 jobs Tier 3. |
| job_offer_responses | migrate | job_offer_responses | Candidate responses to offers; V2 jobs. |
| job_portal_config | migrate | job_portal_config | Job portal configuration; V2 jobs. |
| jobs | migrate | jobs | Job postings root; V2 jobs Tier 1. |
| offer_letters | migrate | offer_letters | Offer letters for job applications; V2 jobs. |
| placement_drives | migrate | placement_drives | Placement/recruitment drives; V2 jobs Tier 1. |
| placement_eligibility_overrides | migrate | placement_eligibility_overrides | Manual eligibility overrides; V2 jobs. |
| placement_eligibility_rules | migrate | placement_eligibility_rules | Deterministic eligibility rules; V2 jobs. |
| student_placement_profiles | migrate | student_placement_profiles | Sensitive student placement data isolated from directory; V2 jobs. |

## Mentorship

| Current table | V2 disposition | V2 target / note | Rationale |
|---|---|---|---|
| mentee_profiles | migrate | mentee_profiles | Mentee profile details; V2 mentorship. |
| mentees | migrate | mentees | Mentee registry; V2 mentorship. |
| mentor_availability | migrate | mentor_availability | Mentor availability slots; V2 mentorship. |
| mentor_calendar_auth | migrate | mentor_calendar_auth | Mentor calendar OAuth tokens; V2 mentorship. |
| mentor_profiles | migrate | mentor_profiles | Mentor profile details; V2 mentorship. |
| mentors | migrate | mentors | Mentor registry; V2 mentorship. |
| mentorship_appointments | merge | mentorship_sessions | Booked mentorship appointments; merge into mentorship_sessions. |
| mentorship_feedback | migrate | mentorship_feedback | Mentorship feedback; V2 mentorship. |
| mentorship_goals | migrate | mentorship_goals | Mentorship learning goals; V2 mentorship. |
| mentorship_messages | migrate | mentorship_messages | Mentorship session messages; V2 mentorship. |
| mentorship_plans | migrate | mentorship_plans | Mentorship plans; V2 mentorship. |
| mentorship_programs | migrate | mentorship_programs | Mentorship programs; V2 mentorship. |
| mentorship_progress | migrate | mentorship_progress | Mentorship milestone progress; V2 mentorship. |
| mentorship_rate_limits | merge | rate_limit_buckets | Mentorship rate limits; merge into rate_limit_buckets. |
| mentorship_relationships | migrate | mentorship_relationships | Mentorship relationships; V2 mentorship. |
| mentorship_requests | migrate | mentorship_requests | Mentorship requests; V2 mentorship. |
| mentorship_session_feedback | merge | mentorship_feedback | Session-specific feedback; merge into mentorship_feedback. |
| mentorship_sessions | migrate | mentorship_sessions | Mentorship sessions; V2 mentorship. |
| mentorships | merge | mentorship_relationships | Legacy mentorships table; fold into mentorship_relationships/requests. |
| sessions_history | merge | mentorship_sessions | Historical mentorship sessions; merge into mentorship_sessions. |

## Messaging

| Current table | V2 disposition | V2 target / note | Rationale |
|---|---|---|---|
| conversation_members | merge | conversation_participants | Duplicate conversation membership concept; merge into conversation_participants. |
| conversation_participants | migrate | conversation_participants | Conversation participant membership; V2 messaging. |
| conversations | migrate | conversations | Messaging conversations root; V2 messaging Tier 1. |
| dm_messages | migrate | dm_messages | Direct message content; V2 messaging. |
| dm_participants | migrate | dm_participants | DM thread participants; V2 messaging. |
| dm_threads | migrate | dm_threads | Direct message threads; V2 messaging. |
| messages | migrate | messages | Message content in conversations; V2 messaging. |
| reported_messages_archived | archive | archive | Archived reported messages; historical moderation data. |
