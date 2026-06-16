# Form/Input Pages Requiring Test Data - Alumni Standalone Frontend

**Project:** Alumni Standalone  
**Generated:** 2025-06-05

---

## Authentication Forms

### 1. Login Form

**Page:** `/login` (Login.js)

**Form Fields:**
- Email (text input, required)
- Password (password input, required)

**Test Data Needed:**
- Valid email: `test@example.com`
- Valid password: `TestPass123!`
- Invalid email: `invalid-email`
- Invalid password: `123` (too short)
- Wrong password for valid email

**Validation Rules:**
- Email must be valid format
- Password must match Supabase Auth requirements

---

### 2. Registration Form

**Page:** `/register` (EnhancedRegister.js)

**Form Fields:**
- Full Name (text input, required)
- Email (text input, required, unique)
- Password (password input, required)
- Confirm Password (password input, required)
- Role (select: student/alumni/employer, required)
- Graduation Year (number input, conditional)
- Degree Program (text input, conditional)
- Department (text input, conditional)
- Company Name (text input, conditional for employer)
- Job Title (text input, conditional for employer)

**Test Data Needed:**
- Valid student profile:
  - Name: `Test Student`
  - Email: `student@example.com`
  - Password: `TestPass123!`
  - Role: `student`
  - Graduation Year: `2025`
  - Degree: `B.Tech Computer Science`
  - Department: `Computer Science`

- Valid alumni profile:
  - Name: `Test Alumni`
  - Email: `alumni@example.com`
  - Password: `TestPass123!`
  - Role: `alumni`
  - Graduation Year: `2020`
  - Degree: `B.Tech Computer Science`
  - Department: `Computer Science`
  - Company: `Tech Corp`
  - Job Title: `Software Engineer`

- Valid employer profile:
  - Name: `Test Employer`
  - Email: `employer@company.com`
  - Password: `TestPass123!`
  - Role: `employer`
  - Company: `Test Company`
  - Job Title: `HR Manager`

- Invalid data:
  - Mismatched passwords
  - Invalid email format
  - Missing required fields
  - Duplicate email

**Validation Rules:**
- Passwords must match
- Email must be unique
- Required fields based on role
- Graduation year must be valid number

---

### 3. Forgot Password Form

**Page:** `/forgot-password` (ForgotPassword.js)

**Form Fields:**
- Email (text input, required)

**Test Data Needed:**
- Registered email: `test@example.com`
- Unregistered email: `nonexistent@example.com`
- Invalid email format: `invalid-email`

**Validation Rules:**
- Email must be valid format
- Email must be registered

---

### 4. Update Password Form

**Page:** `/update-password` (UpdatePassword.js)

**Form Fields:**
- Current Password (password input, required)
- New Password (password input, required)
- Confirm New Password (password input, required)

**Test Data Needed:**
- Valid current password: `OldPass123!`
- Valid new password: `NewPass123!`
- Invalid current password: `WrongPass123!`
- Mismatched new passwords
- Weak new password: `123`

**Validation Rules:**
- Current password must be correct
- New passwords must match
- New password must meet strength requirements

---

### 5. Email Verification Form

**Page:** `/verify-email` (VerifyEmailPage.js)

**Form Fields:**
- Verification Code (text input, required, 6 digits)

**Test Data Needed:**
- Valid 6-digit code: `123456`
- Invalid code: `000000`
- Expired code
- Wrong format: `abc123`

**Validation Rules:**
- Code must be 6 digits
- Code must match sent code
- Code must not be expired

---

## Profile Forms

### 6. Profile Completion Form

**Page:** `/complete-profile` (ProfileCompletion.jsx)

**Form Fields:**
- Full Name (text input, required)
- Bio (textarea, optional)
- Location (text input, optional)
- Current Job Title (text input, optional)
- Company Name (text input, optional)
- Graduation Year (number input, required for alumni/student)
- Degree Program (text input, required for alumni/student)
- Department (text input, required for alumni/student)
- LinkedIn URL (text input, optional)
- Twitter URL (text input, optional)
- GitHub URL (text input, optional)
- Profile Picture (file upload, optional)

**Test Data Needed:**
- Complete profile:
  - Name: `Test User`
  - Bio: `Software engineer with 5 years experience`
  - Location: `Chennai, India`
  - Job Title: `Software Engineer`
  - Company: `Tech Corp`
  - Graduation Year: `2020`
  - Degree: `B.Tech Computer Science`
  - Department: `Computer Science`
  - LinkedIn: `https://linkedin.com/in/test`
  - Twitter: `https://twitter.com/test`
  - GitHub: `https://github.com/test`

- Minimal profile:
  - Name: `Minimal User`
  - Graduation Year: `2021`
  - Degree: `B.Sc`
  - Department: `Physics`

- Invalid data:
  - Missing required fields
  - Invalid URL formats
  - Invalid graduation year (future date)

**Validation Rules:**
- Required fields based on role
- URLs must be valid format
- Graduation year must be reasonable

---

### 7. Profile Edit Form

**Page:** `/profile` (Profile.js)

**Form Fields:**
- Same as Profile Completion Form
- Plus degree management (add/remove degrees)

**Test Data Needed:**
- Same as Profile Completion
- Multiple degrees:
  - Degree 1: `B.Tech Computer Science`, 2020
  - Degree 2: `M.Tech AI`, 2022

**Validation Rules:**
- Same as Profile Completion
- Degrees must have valid data

---

### 8. Security Password Form

**Page:** `/profile/security` (Security.jsx)

**Form Fields:**
- Current Password (password input, required)
- New Password (password input, required)
- Confirm New Password (password input, required)

**Test Data Needed:**
- Same as Update Password Form

**Validation Rules:**
- Same as Update Password Form

---

### 9. Security Question Form

**Page:** `/profile/security` (Security.jsx)

**Form Fields:**
- Security Question (select, required)
- Security Answer (text input, required)

**Test Data Needed:**
- Valid question: `What is your mother's maiden name?`
- Valid answer: `Smith`
- Empty answer

**Validation Rules:**
- Question must be selected
- Answer must not be empty

---

## Directory Forms

### 10. Connection Request Form

**Page:** `/directory/:id` (AlumniProfile.jsx)

**Form Fields:**
- Connection Message (textarea, optional)

**Test Data Needed:**
- Valid message: `Hi, I'd like to connect with you`
- Empty message
- Long message (test max length)

**Validation Rules:**
- Message may be empty
- Message may have max length

---

## Jobs Forms

### 11. Job Posting Form

**Page:** `/jobs/post` (PostJob.js)

**Form Fields:**
- Job Title (text input, required)
- Company (select or text input, required)
- Job Type (select: full-time/part-time/contract/internship, required)
- Experience Level (select: entry/mid/senior/executive, required)
- Department (text input, optional)
- Location (text input, optional)
- Remote (checkbox, optional)
- Salary Min (number input, optional)
- Salary Max (number input, optional)
- Description (textarea, required)
- Requirements (textarea, optional)
- Responsibilities (textarea, optional)
- Benefits (textarea, optional)
- Application Deadline (date input, optional)
- External Link (text input, optional for external jobs)
- Resume Upload (file upload, optional)

**Test Data Needed:**
- Complete job posting:
  - Title: `Software Engineer`
  - Company: `Tech Corp`
  - Type: `full-time`
  - Experience: `mid`
  - Department: `Engineering`
  - Location: `Chennai, India`
  - Remote: `true`
  - Salary Min: `1000000`
  - Salary Max: `2000000`
  - Description: `We are looking for a software engineer...`
  - Requirements: `3+ years experience, React, Node.js`
  - Responsibilities: `Develop web applications`
  - Benefits: `Health insurance, flexible hours`
  - Deadline: `2025-12-31`

- Minimal job posting:
  - Title: `Developer`
  - Company: `Test Company`
  - Type: `full-time`
  - Experience: `entry`
  - Description: `Junior developer position`

- External job:
  - Title: `External Job`
  - Company: `External Company`
  - Type: `contract`
  - Experience: `mid`
  - External Link: `https://example.com/apply`

- Invalid data:
  - Missing required fields
  - Salary max < salary min
  - Invalid external link format
  - Invalid date format

**Validation Rules:**
- Required fields must be filled
- Salary max must be >= salary min
- External link must be valid URL
- Date must be valid format

---

### 12. Job Application Form

**Page:** `/jobs/:id` (JobDetails.js)

**Form Fields:**
- Cover Letter (textarea, optional)
- Resume Upload (file upload, required if no resume on profile)
- Additional Documents (file upload, optional)

**Test Data Needed:**
- Valid application:
  - Cover Letter: `I am interested in this position...`
  - Resume: `resume.pdf`

- Application without cover letter:
  - Resume: `resume.pdf`

- Invalid data:
  - Missing resume
  - Invalid file format
  - File too large

**Validation Rules:**
- Resume must be provided if not on profile
- File must be valid format (PDF, DOC, DOCX)
- File must be within size limits

---

### 13. Job Alert Form

**Page:** `/jobs/alerts` (JobAlerts.js)

**Form Fields:**
- Alert Name (text input, required)
- Keywords (text input, optional)
- Department (text input, optional)
- Location (text input, optional)
- Job Type (select, optional)
- Experience Level (select, optional)
- Salary Min (number input, optional)
- Salary Max (number input, optional)

**Test Data Needed:**
- Complete alert:
  - Name: `Software Jobs`
  - Keywords: `React, Node.js`
  - Department: `Engineering`
  - Location: `Chennai`
  - Type: `full-time`
  - Experience: `mid`
  - Salary Min: `1000000`

- Minimal alert:
  - Name: `My Alert`

- Invalid data:
  - Missing name
  - Salary max < salary min

**Validation Rules:**
- Alert name required
- Salary max must be >= salary min

---

### 14. Company Profile Form

**Page:** `/company/edit` (EditCompanyProfile.jsx)

**Form Fields:**
- Company Name (text input, required)
- Industry (text input, optional)
- Location (text input, optional)
- Website (text input, optional)
- Description (textarea, optional)
- Company Logo (file upload, optional)
- Company Size (select, optional)

**Test Data Needed:**
- Complete profile:
  - Name: `Tech Corp`
  - Industry: `Technology`
  - Location: `Chennai, India`
  - Website: `https://techcorp.com`
  - Description: `Leading technology company`
  - Size: `100-500`

- Minimal profile:
  - Name: `Test Company`

- Invalid data:
  - Missing name
  - Invalid website format

**Validation Rules:**
- Company name required
- Website must be valid URL

---

## Events Forms

### 15. Event Creation Form

**Page:** `/events/new` (CreateEvent.js)

**Form Fields:**
- Event Title (text input, required)
- Event Type (select: webinar/workshop/meetup/conference, required)
- Description (textarea, required)
- Start Date (date input, required)
- Start Time (time input, required)
- End Date (date input, required)
- End Time (time input, required)
- Location (text input, optional)
- Virtual Link (text input, optional for virtual events)
- Max Attendees (number input, optional)
- Registration Deadline (date input, optional)
- Event Image (file upload, optional)

**Test Data Needed:**
- Complete event:
  - Title: `Tech Talk 2025`
  - Type: `webinar`
  - Description: `Annual technology conference`
  - Start Date: `2025-07-01`
  - Start Time: `10:00`
  - End Date: `2025-07-01`
  - End Time: `12:00`
  - Location: `Virtual`
  - Virtual Link: `https://zoom.us/j/123456`
  - Max Attendees: `100`
  - Registration Deadline: `2025-06-30`

- In-person event:
  - Title: `Alumni Meetup`
  - Type: `meetup`
  - Description: `Networking event`
  - Start Date: `2025-08-15`
  - Start Time: `18:00`
  - End Date: `2025-08-15`
  - End Time: `21:00`
  - Location: `Chennai`

- Invalid data:
  - Missing required fields
  - End date before start date
  - End time before start time
  - Invalid virtual link format
  - Registration deadline after event date

**Validation Rules:**
- Required fields must be filled
- End date/time must be after start date/time
- Virtual link must be valid URL
- Registration deadline must be before event date

---

### 16. Event Feedback Form

**Page:** `/events/:id/feedback` (EventFeedback.js)

**Form Fields:**
- Overall Rating (select: 1-5 stars, required)
- Content Rating (select: 1-5 stars, optional)
- Organization Rating (select: 1-5 stars, optional)
- Comments (textarea, optional)

**Test Data Needed:**
- Complete feedback:
  - Overall: `5`
  - Content: `4`
  - Organization: `5`
  - Comments: `Great event, well organized`

- Minimal feedback:
  - Overall: `4`

- Invalid data:
  - Missing overall rating

**Validation Rules:**
- Overall rating required
- Ratings must be 1-5

---

## Groups Forms

### 17. Group Creation Form

**Page:** `/groups/new` (CreateGroup.js)

**Form Fields:**
- Group Name (text input, required)
- Description (textarea, optional)
- Privacy (select: public/private, required)
- Tags (text input, optional, comma-separated)
- Group Avatar (file upload, optional)

**Test Data Needed:**
- Complete group:
  - Name: `Tech Enthusiasts`
  - Description: `Group for technology enthusiasts`
  - Privacy: `public`
  - Tags: `tech, programming, networking`

- Private group:
  - Name: `Private Alumni Group`
  - Description: `Private group for alumni`
  - Privacy: `private`

- Invalid data:
  - Missing name
  - Name too long
  - Description too long

**Validation Rules:**
- Group name required
- Name max length: 100
- Description max length: 2000

---

### 18. Group Settings Form

**Page:** `/groups/:id/manage` (GroupManage.jsx)

**Form Fields:**
- Group Name (text input, required)
- Description (textarea, optional)
- Privacy (select: public/private, required)
- Tags (text input, optional, comma-separated)
- Alumni Only (checkbox, optional)

**Test Data Needed:**
- Same as Group Creation Form

**Validation Rules:**
- Same as Group Creation Form

---

### 19. Group Invite Form

**Page:** `/groups/:id/manage` (GroupManage.jsx)

**Form Fields:**
- Invite Email (text input, required)

**Test Data Needed:**
- Valid email: `invite@example.com`
- Invalid email: `invalid-email`
- Already member email

**Validation Rules:**
- Email must be valid format
- Email must not already be member

---

## Mentorship Forms

### 20. Mentor Registration Form

**Page:** `/mentorship?tab=settings&mode=mentor` (MentorRegistrationForm.js)

**Form Fields:**
- Headline (text input, required)
- Expertise Areas (text input, required, comma-separated)
- Experience Years (number input, required)
- Bio (textarea, required)
- Availability (select: flexible/weekdays/weekends, required)
- Max Mentees (number input, required)
- Mentorship Topics (textarea, optional)
- Preferred Communication (select: email/video/chat, optional)

**Test Data Needed:**
- Complete profile:
  - Headline: `Senior Software Engineer Mentor`
  - Expertise: `React, Node.js, System Design`
  - Experience: `10`
  - Bio: `10 years experience in software development...`
  - Availability: `flexible`
  - Max Mentees: `5`
  - Topics: `Career guidance, technical interviews`
  - Communication: `video`

- Minimal profile:
  - Headline: `Tech Mentor`
  - Expertise: `Programming`
  - Experience: `5`
  - Bio: `Experienced developer`
  - Availability: `weekends`
  - Max Mentees: `3`

- Invalid data:
  - Missing required fields
  - Experience must be positive number
  - Max mentees must be positive number

**Validation Rules:**
- Required fields must be filled
- Experience must be >= 0
- Max mentees must be >= 1

---

### 21. Mentee Registration Form

**Page:** `/mentorship?tab=settings&mode=mentee` (MenteeRegistrationForm.js)

**Form Fields:**
- Goals (textarea, required)
- Preferred Topics (text input, optional, comma-separated)
- Availability (select: flexible/weekdays/weekends, required)
- Preferred Mentor Type (select: industry/academic/peer, optional)

**Test Data Needed:**
- Complete profile:
  - Goals: `Looking for career guidance in software engineering`
  - Topics: `React, Node.js, System Design`
  - Availability: `weekends`
  - Type: `industry`

- Minimal profile:
  - Goals: `Need mentorship`
  - Availability: `flexible`

- Invalid data:
  - Missing goals
  - Goals too short

**Validation Rules:**
- Goals required
- Goals minimum length

---

### 22. Mentorship Request Form

**Page:** `/mentorship/mentor/:id` (MentorProfile.js)

**Form Fields:**
- Message (textarea, required)
- Goals (textarea, optional)
- Availability (text input, optional)

**Test Data Needed:**
- Complete request:
  - Message: `Hi, I would like to request mentorship...`
  - Goals: `Career guidance, technical skills`
  - Availability: `Weekends`

- Minimal request:
  - Message: `Please mentor me`

- Invalid data:
  - Missing message
  - Message too short

**Validation Rules:**
- Message required
- Message minimum length

---

### 23. Session Scheduling Form

**Page:** `/mentorship` (ScheduleSession.jsx)

**Form Fields:**
- Scheduled Start Time (datetime input, required)
- Scheduled End Time (datetime input, required)
- Timezone (select, required)
- Meeting URL (text input, optional)
- Session Notes (textarea, optional)
- Duration Minutes (number input, optional)

**Test Data Needed:**
- Complete session:
  - Start: `2025-07-01T10:00:00`
  - End: `2025-07-01T10:30:00`
  - Timezone: `Asia/Kolkata`
  - Meeting URL: `https://zoom.us/j/123456`
  - Notes: `First mentorship session`
  - Duration: `30`

- Minimal session:
  - Start: `2025-07-01T10:00:00`
  - End: `2025-07-01T10:30:00`
  - Timezone: `Asia/Kolkata`

- Invalid data:
  - Missing required fields
  - End time before start time
  - Invalid meeting URL format

**Validation Rules:**
- Required fields must be filled
- End time must be after start time
- Meeting URL must be valid if provided

---

## Messages Forms

### 24. New Conversation Form

**Page:** `/messages` (NewConversationModal.js)

**Form Fields:**
- Recipient (select or search, required)
- Initial Message (textarea, required)

**Test Data Needed:**
- Valid conversation:
  - Recipient: `Test User`
  - Message: `Hi, how are you?`

- Invalid data:
  - Missing recipient
  - Missing message
  - Message too short

**Validation Rules:**
- Recipient required
- Message required
- Message minimum length

---

### 25. Message Input Form

**Page:** `/messages` (ChatWindow.js)

**Form Fields:**
- Message (textarea, required)
- Attachment (file upload, optional)

**Test Data Needed:**
- Valid message: `Hello!`
- Message with attachment: `Check this file` + file
- Empty message (should not send)
- Long message (test max length)

**Validation Rules:**
- Message required
- Message max length
- Attachment file type restrictions

---

## Notification Forms

### 26. Notification Settings Form

**Page:** `/settings/notifications` (NotificationSettings.jsx)

**Form Fields:**
- Digest Preference (select: daily/weekly/never, required)
- Notification Toggles (checkboxes for each type):
  - Connections & Networking
  - Messages & Chat
  - Jobs & Applications
  - Mentorship
  - Events
  - System Alerts

**Test Data Needed:**
- Daily digest:
  - Digest: `daily`
  - All toggles: `enabled`

- Weekly digest:
  - Digest: `weekly`
  - Some toggles: `disabled`

- No digest:
  - Digest: `never`
  - Critical only: `enabled`

**Validation Rules:**
- Digest preference required
- At least one notification type should be enabled

---

## Admin Forms

### 27. User Approval Form

**Page:** `/admin/users` (AdminUsersPage.jsx)

**Form Fields:**
- Approval Decision (select: approve/reject, required)
- Rejection Reason (textarea, optional if reject)

**Test Data Needed:**
- Approve:
  - Decision: `approve`

- Reject with reason:
  - Decision: `reject`
  - Reason: `Profile incomplete`

- Reject without reason:
  - Decision: `reject`

**Validation Rules:**
- Decision required
- Reason required if reject

---

### 28. Group Approval Form

**Page:** `/admin/groups` (AdminGroupsPage.jsx)

**Form Fields:**
- Approval Decision (select: approve/reject, required)
- Rejection Reason (textarea, optional if reject)

**Test Data Needed:**
- Same as User Approval Form

**Validation Rules:**
- Same as User Approval Form

---

### 29. Email Template Form

**Page:** `/admin/email-templates/new` (EmailTemplateEditor.jsx)

**Form Fields:**
- Template Name (text input, required)
- Subject (text input, required)
- Body (textarea, required)
- Variables (text input, optional, comma-separated)

**Test Data Needed:**
- Complete template:
  - Name: `Welcome Email`
  - Subject: `Welcome to Alumni Portal`
  - Body: `Hello {{name}}, welcome to our platform...`
  - Variables: `name, email`

- Minimal template:
  - Name: `Test Template`
  - Subject: `Test`
  - Body: `Test body`

- Invalid data:
  - Missing required fields
  - Invalid variable format

**Validation Rules:**
- Required fields must be filled
- Variables must be valid format

---

## Contact Forms

### 30. Contact Us Form

**Page:** `/contact` (ContactUs.js)

**Form Fields:**
- Name (text input, required)
- Email (text input, required)
- Role (select, required)
- Subject (text input, required)
- Message (textarea, required)

**Test Data Needed:**
- Complete message:
  - Name: `Test User`
  - Email: `test@example.com`
  - Role: `alumni`
  - Subject: `Question about jobs`
  - Message: `How do I post a job?`

- Invalid data:
  - Missing required fields
  - Invalid email format
  - Message too short

**Validation Rules:**
- All fields required
- Email must be valid format
- Message minimum length

---

## Summary

| Category | Forms | Total |
|----------|-------|-------|
| Authentication | 5 | 5 |
| Profile | 4 | 4 |
| Directory | 1 | 1 |
| Jobs | 4 | 4 |
| Events | 2 | 2 |
| Groups | 3 | 3 |
| Mentorship | 4 | 4 |
| Messages | 2 | 2 |
| Notifications | 1 | 1 |
| Admin | 3 | 3 |
| Contact | 1 | 1 |
| **Total** | **30** | **30** |

### Common Validation Patterns

1. **Required Fields:** Most forms have required field validation
2. **Email Validation:** Email fields must be valid format
3. **Password Validation:** Passwords must meet strength requirements
4. **URL Validation:** URL fields must be valid format
5. **Date Validation:** Dates must be valid and in logical order
6. **Number Validation:** Numbers must be positive where applicable
7. **Length Validation:** Text fields have min/max length constraints
8. **File Validation:** File uploads have type and size restrictions

### Test Data Priority

**High Priority (Core Flows):**
- Login, Registration, Profile Completion, Job Posting, Event Creation, Group Creation

**Medium Priority (Secondary Flows):**
- Job Application, Mentorship Request, Connection Request, Message Sending

**Low Priority (Admin/Settings):**
- Admin approval forms, Notification settings, Email templates
