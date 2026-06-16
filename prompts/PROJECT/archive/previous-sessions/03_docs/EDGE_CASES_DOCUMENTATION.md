# Edge Cases Documentation

This document describes edge cases and error scenarios tested in the E2E test suite, along with expected behavior and mitigation strategies.

## Table of Contents
- [Validation Errors](#validation-errors)
- [Business Logic Errors](#business-logic-errors)
- [Database Constraint Violations](#database-constraint-violations)
- [Concurrency Errors](#concurrency-errors)
- [Cleanup Edge Cases](#cleanup-edge-cases)
- [Error Message Quality](#error-message-quality)
- [Application Stability](#application-stability)

---

## Validation Errors

### 1. Invalid Email Format
**Scenario**: User attempts to register with an invalid email format (e.g., "invalid-email")

**Expected Behavior**:
- Frontend validation shows error message immediately
- Error message: "Invalid email format" or similar
- Form submission is blocked

**Test Coverage**: `error_handling.spec.ts` - "register with invalid email shows error message"

**Mitigation**:
- Client-side email regex validation
- Server-side email format validation
- Clear error messaging

---

### 2. Weak Password
**Scenario**: User attempts to register with a weak password (e.g., "123")

**Expected Behavior**:
- Frontend validation shows password strength error
- Error message: "Password must be at least 8 characters" or similar
- Form submission is blocked

**Test Coverage**: `error_handling.spec.ts` - "register with weak password shows error message"

**Mitigation**:
- Client-side password strength meter
- Server-side password policy enforcement
- Clear password requirements displayed to user

---

### 3. Missing Required Fields
**Scenario**: User attempts to create job/event/group without required fields

**Expected Behavior**:
- Frontend validation shows which fields are missing
- Error message: "Required field missing" or similar
- Form submission is blocked

**Test Coverage**: 
- `error_handling.spec.ts` - "create job with missing fields shows form validation error"
- `error_handling.spec.ts` - "create event with missing required fields shows validation error"
- `error_handling.spec.ts` - "create group with missing name shows validation error"

**Mitigation**:
- Required field indicators (asterisks)
- Real-time validation
- Clear error messages per field

---

### 4. File Size Exceeded
**Scenario**: User attempts to upload resume >10MB

**Expected Behavior**:
- Frontend validation checks file size before upload
- Error message: "File size exceeds 10MB limit"
- Upload is blocked

**Test Coverage**: `error_handling.spec.ts` - "upload resume >10MB shows file size error"

**Mitigation**:
- Client-side file size validation
- Server-side file size limit
- Clear file size requirements displayed

---

## Business Logic Errors

### 5. Duplicate Job Application
**Scenario**: Student attempts to apply to the same job twice

**Expected Behavior**:
- System detects duplicate application
- Error message: "You have already applied to this job"
- Second application is prevented

**Test Coverage**: `error_handling.spec.ts` - "student applying to same job twice shows 'Already applied' error"

**Mitigation**:
- Unique constraint on (job_id, applicant_id)
- Check for existing application before insert
- Clear error message to user

---

### 6. Unverified User Actions
**Scenario**: Unverified user tries to apply to jobs or post content

**Expected Behavior**:
- System checks user verification status
- Error message: "Please verify your email first" or "Awaiting approval"
- Action is blocked

**Test Coverage**: 
- `error_handling.spec.ts` - "unverified user trying to apply shows 'Verify email first' error"
- `error_handling.spec.ts` - "pending approval user trying to post job shows 'Awaiting approval' error"

**Mitigation**:
- Check approval_status before allowing actions
- Redirect to approval status page
- Clear messaging about approval requirements

---

### 7. Blocked User Messaging
**Scenario**: Blocked user attempts to message another user

**Expected Behavior**:
- System checks blocking status
- Error message: "You cannot message this user"
- Message sending is blocked

**Test Coverage**: `error_handling.spec.ts` - "blocked users trying to message shows 'You cannot message this user' error"

**Mitigation**:
- Check blocking status before allowing messages
- Block list stored in database
- Clear error message

---

### 8. Permission-Based Restrictions
**Scenario**: User attempts action outside their role permissions

**Expected Behavior**:
- System checks user role and permissions
- Error message: "You do not have permission to perform this action"
- Action is blocked or redirected

**Test Coverage**:
- `error_handling.spec.ts` - "student cannot post jobs (permission error)"
- `error_handling.spec.ts` - "employer cannot create events (permission error)"

**Mitigation**:
- Role-based access control (RBAC)
- Permission checks on all sensitive actions
- Clear error messages or redirects

---

## Database Constraint Violations

### 9. Foreign Key Constraint Violation
**Scenario**: Attempt to create job with invalid company_id

**Expected Behavior**:
- Database rejects insert with FK constraint error
- Error message: "Foreign key constraint violation"
- Record is not created

**Test Coverage**: `error_handling.spec.ts` - "create job with invalid company_id shows FK constraint error"

**Mitigation**:
- Validate company_id exists before insert
- Provide dropdown selection for valid companies
- Clear error message if constraint violated

---

### 10. Cascade Deletion
**Scenario**: Attempt to delete group with active members

**Expected Behavior**:
- Either:
  - Group deletion cascades to delete members (ON DELETE CASCADE)
  - Or deletion is prevented with error message

**Test Coverage**: `error_handling.spec.ts` - "delete group with active members cascades correctly"

**Mitigation**:
- Define cascade behavior in schema
- Warn user before deletion
- Provide option to delete or reassign members

---

### 11. Unique Constraint Violation
**Scenario**: Attempt to create profile with duplicate email

**Expected Behavior**:
- Database rejects insert with unique constraint error
- Error message: "Email already registered"
- Record is not created

**Test Coverage**: `error_handling.spec.ts` - "unique constraint on email prevents duplicate registrations"

**Mitigation**:
- Check for existing email before insert
- Offer login instead of registration
- Clear error message

---

## Concurrency Errors

### 12. Simultaneous Job Applications
**Scenario**: Two students apply to the same job simultaneously

**Expected Behavior**:
- Both applications are recorded successfully
- No race conditions or lost updates
- Database handles concurrent inserts

**Test Coverage**: `error_handling.spec.ts` - "two students simultaneously applying - both applications recorded"

**Mitigation**:
- Use database constraints for uniqueness
- Optimistic locking if needed
- Idempotent operations

---

### 13. Concurrent User Approval
**Scenario**: Two admins approve the same pending user simultaneously

**Expected Behavior**:
- Only one approval is processed (idempotent)
- Final state is "approved"
- No duplicate approvals

**Test Coverage**: `error_handling.spec.ts` - "two admins approving same pending user - idempotent"

**Mitigation**:
- Check current status before update
- Use conditional updates
- Idempotent approval logic

---

### 14. Concurrent Event RSVP
**Scenario**: Two users RSVP to the same event simultaneously

**Expected Behavior**:
- Both RSVPs are recorded successfully
- Attendee count is accurate
- No race conditions

**Test Coverage**: `error_handling.spec.ts` - "concurrent RSVP to same event - both recorded"

**Mitigation**:
- Use database constraints
- Atomic operations
- Real-time attendee count updates

---

## Cleanup Edge Cases

### 15. Invalid e2e_run_id Cleanup
**Scenario**: Attempt to cleanup test data with invalid e2e_run_id

**Expected Behavior**:
- Cleanup operation completes without error
- No rows affected (safe no-op)
- No error thrown

**Test Coverage**: `error_handling.spec.ts` - "cleanup with invalid e2e_run_id - no rows affected (safe)"

**Mitigation**:
- Use DELETE with WHERE clause
- Handle zero rows affected gracefully
- No error on no-op operations

---

### 16. Cascade Cleanup
**Scenario**: Cleanup job with dependent applications

**Expected Behavior**:
- Either:
  - Job deletion cascades to delete applications
  - Or deletion is prevented with clear error

**Test Coverage**: `error_handling.spec.ts` - "cleanup with FK dependencies - cascades correctly"

**Mitigation**:
- Define cascade behavior in schema
- Clean up dependent records first
- Use transaction for atomic cleanup

---

### 17. Idempotent Cleanup
**Scenario**: Re-run cleanup operation on same e2e_run_id

**Expected Behavior**:
- Second cleanup completes without error
- No error on already-deleted records
- Operation is idempotent

**Test Coverage**: `error_handling.spec.ts` - "re-run cleanup - idempotent (does not fail on second run)"

**Mitigation**:
- Use DELETE with WHERE clause
- Handle already-deleted records gracefully
- No error on no-op operations

---

### 18. Missing Table Cleanup
**Scenario**: Attempt to cleanup from non-existent table

**Expected Behavior**:
- Error is caught and handled gracefully
- Clear error message about missing table
- Does not crash cleanup process

**Test Coverage**: `error_handling.spec.ts` - "cleanup handles missing tables gracefully"

**Mitigation**:
- Check table existence before cleanup
- Handle table not found errors
- Graceful degradation

---

## Error Message Quality

### 19. User-Friendly Error Messages
**Scenario**: User encounters any error

**Expected Behavior**:
- Error messages are clear and actionable
- Messages explain what went wrong
- Messages suggest next steps

**Test Coverage**: `error_handling.spec.ts` - "error messages are user-friendly and actionable"

**Mitigation**:
- Use plain language (no technical jargon)
- Provide specific guidance
- Include helpful links or buttons

---

### 20. Helpful Next Steps
**Scenario**: User encounters access denied error

**Expected Behavior**:
- Error message includes helpful next steps
- Options: "Go back", "Contact admin", "Return to dashboard"
- Clear navigation path

**Test Coverage**: `error_handling.spec.ts` - "error messages include helpful next steps"

**Mitigation**:
- Include action buttons in error UI
- Provide navigation options
- Contact information for support

---

### 21. Consistent Error Messaging
**Scenario**: User encounters errors across different pages

**Expected Behavior**:
- Error messages are consistent in tone and format
- Similar errors have similar messages
- No confusing or conflicting messages

**Test Coverage**: `error_handling.spec.ts` - "error messages are consistent across the application"

**Mitigation**:
- Use centralized error message library
- Maintain error message style guide
- A/B test error messages for clarity

---

## Application Stability

### 22. No Crash on Invalid Input
**Scenario**: User submits invalid data

**Expected Behavior**:
- Application does not crash
- Page remains responsive
- Validation errors are shown

**Test Coverage**: `error_handling.spec.ts` - "application does not crash on invalid input"

**Mitigation**:
- Client-side validation
- Server-side validation
- Error boundaries in React

---

### 23. Graceful Network Error Handling
**Scenario**: Network errors occur during API calls

**Expected Behavior**:
- Application handles errors gracefully
- Shows loading/error states
- Allows retry

**Test Coverage**: `error_handling.spec.ts` - "application handles network errors gracefully"

**Mitigation**:
- Try-catch on all API calls
- Show error states to user
- Retry mechanism for transient errors

---

### 24. Recovery from Temporary Errors
**Scenario**: Temporary error occurs (e.g., timeout)

**Expected Behavior**:
- Application recovers on retry
- No permanent state corruption
- User can continue using app

**Test Coverage**: `error_handling.spec.ts` - "application recovers from temporary errors"

**Mitigation**:
- Idempotent operations
- Retry logic with exponential backoff
- State rollback on failure

---

## Testing Strategy

### Automated Testing
- All edge cases covered in E2E tests
- Tests run in CI/CD pipeline
- Regular test execution

### Manual Testing
- Test edge cases in staging environment
- Verify error messages are user-friendly
- Check application stability

### Monitoring
- Track error rates in production
- Alert on unexpected error patterns
- Monitor application stability metrics

---

## Best Practices

### Error Handling
1. **Validate Early**: Validate input at the earliest possible point
2. **Clear Messages**: Use clear, actionable error messages
3. **Graceful Degradation**: Fail gracefully, don't crash
4. **Logging**: Log all errors for debugging
5. **User Feedback**: Provide feedback on all actions

### Database Design
1. **Constraints**: Use database constraints for data integrity
2. **Cascades**: Define cascade behavior for relationships
3. **Indexes**: Add indexes for performance
4. **Transactions**: Use transactions for multi-step operations

### Concurrency
1. **Idempotency**: Design operations to be idempotent
2. **Optimistic Locking**: Use version numbers for updates
3. **Atomic Operations**: Use database-level atomicity
4. **Retry Logic**: Implement retry with backoff

---

## Related Documentation
- [E2E Testing Guide](./testing/E2E_TESTING_GUIDE.md)
- [Known Limitations](./KNOWN_LIMITATIONS.md)
- [Database Schema](../supabase/migrations/)
- [API Documentation](../docs/API.md)

---

## Last Updated
June 5, 2026
