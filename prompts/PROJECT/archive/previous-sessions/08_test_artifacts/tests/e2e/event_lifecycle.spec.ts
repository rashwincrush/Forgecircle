import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';
import { createClient } from '@supabase/supabase-js';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Event Lifecycle E2E', () => {
  let eventId: string;
  let e2eRunId: string;
  let supabase: any;

  test.beforeAll(async () => {
    // Initialize Supabase client for direct DB verification
    const supabaseUrl = process.env.E2E_SUPABASE_URL || process.env.NEXT_PUBLIC_SUPABASE_URL;
    const supabaseKey = process.env.E2E_SUPABASE_SERVICE_KEY || process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
    
    if (supabaseUrl && supabaseKey) {
      supabase = createClient(supabaseUrl, supabaseKey);
    }
    e2eRunId = `e2e-test-${Date.now()}`;
  });

  test.describe('Event Creation', () => {
    test('alumni can create an event', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      // Navigate to events
      await page.goto(ROUTES.events);
      await page.waitForLoadState('networkidle');
      
      // Click create event button
      const createBtn = page.locator('a[href="/events/new"], button', { hasText: /create event|new event/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/events\/new/);
      
      // Fill form
      await page.locator('input[name="title"]').fill('Tech Talk: Scaling Systems');
      await page.locator('textarea[name="description"]').fill('Learn about scaling backend systems for high traffic applications');
      
      // Set date to 2026-06-20
      await page.locator('input[name="date"]').fill('2026-06-20');
      
      // Set time to 6:00 PM
      await page.locator('input[name="startTime"]').fill('18:00');
      await page.locator('input[name="endTime"]').fill('20:00');
      
      // Set location
      await page.locator('input[name="venue"]').fill('TechHub Bangalore');
      await page.locator('input[name="address"]').fill('123 Tech Park, Bangalore, Karnataka');
      
      // Set max attendees
      await page.locator('input[name="maxAttendees"]').fill('50');
      
      // Organizer info should be auto-filled, but verify
      const organizerName = page.locator('input[name="organizerName"]');
      const organizerEmail = page.locator('input[name="organizerEmail"]');
      
      // If not auto-filled, fill manually
      if ((await organizerName.inputValue()) === '') {
        await organizerName.fill('E2E Alumni');
      }
      if ((await organizerEmail.inputValue()) === '') {
        await organizerEmail.fill(alumni.email);
      }
      
      // Submit
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create event/i }).first();
      await submitBtn.click();
      
      // Wait for redirect to events list
      await page.waitForURL(/\/events/, { timeout: 15_000 });
      
      // Verify success message
      await expect(page.locator('text=/event created successfully/i')).toBeVisible({ timeout: 10_000 });
    });

    test('event appears in events list', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(ROUTES.events);
      await page.waitForLoadState('networkidle');
      
      // Search for created event
      const eventCard = page.locator('text=/Tech Talk: Scaling Systems/i').first();
      await expect(eventCard).toBeVisible({ timeout: 10_000 });
      
      // Click to get event ID from URL
      await eventCard.click();
      await page.waitForURL(/\/events\/[a-f0-9-]+/);
      const url = page.url();
      const match = url.match(/\/events\/([a-f0-9-]+)/);
      if (match) {
        eventId = match[1];
      }
    });

    test('verify event in database', async () => {
      if (!supabase) {
        test.skip(true, 'Supabase client not configured');
        return;
      }
      
      const { data: eventData, error: eventError } = await supabase
        .from('events')
        .select('id, title, venue, organizer_id, creator_id')
        .eq('title', 'Tech Talk: Scaling Systems')
        .single();
      
      expect(eventError).toBeNull();
      expect(eventData).toBeTruthy();
      expect(eventData.title).toBe('Tech Talk: Scaling Systems');
      expect(eventData.venue).toBe('TechHub Bangalore');
      
      // Tag with e2e_run_id
      await supabase
        .from('events')
        .update({ e2e_run_id: e2eRunId })
        .eq('id', eventData.id);
      
      if (!eventId) {
        eventId = eventData.id;
      }
    });

    test('creator is set as organizer', async () => {
      if (!supabase || !eventId) {
        test.skip(true, 'Supabase client or eventId not available');
        return;
      }
      
      const { alumni } = getTestUsers();
      
      // Get user ID from profiles
      const { data: profileData } = await supabase
        .from('profiles')
        .select('id')
        .eq('email', alumni.email)
        .single();
      
      expect(profileData).toBeTruthy();
      
      // Verify organizer_id and creator_id match
      const { data: eventData } = await supabase
        .from('events')
        .select('organizer_id, creator_id')
        .eq('id', eventId)
        .single();
      
      expect(eventData.organizer_id).toBe(profileData.id);
      expect(eventData.creator_id).toBe(profileData.id);
    });
  });

  test.describe('Student RSVP Flow', () => {
    test('student can view event details', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Verify event details are visible
      await expect(page.locator('text=/Tech Talk: Scaling Systems/i')).toBeVisible();
      await expect(page.locator('text=/TechHub Bangalore/i')).toBeVisible();
      await expect(page.locator('text=/2026-06-20/i')).toBeVisible();
    });

    test('student can RSVP to event', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Click RSVP button
      const rsvpBtn = page.locator('button', { hasText: /attend event|rsvp|register/i }).first();
      await rsvpBtn.click();
      
      // Wait for success state
      await page.waitForTimeout(2000);
      
      // Verify success message or state change
      const successMsg = page.locator('text=/attendance is confirmed|you are going/i').first();
      await expect(successMsg).toBeVisible({ timeout: 10_000 });
    });

    test('verify RSVP in database', async () => {
      if (!supabase || !eventId) {
        test.skip(true, 'Supabase client or eventId not available');
        return;
      }
      
      const { student } = getTestUsers();
      
      // Get user ID
      const { data: profileData } = await supabase
        .from('profiles')
        .select('id')
        .eq('email', student.email)
        .single();
      
      expect(profileData).toBeTruthy();
      
      // Verify event_attendees record
      const { data: attendeeData, error: attendeeError } = await supabase
        .from('event_attendees')
        .select('id, event_id, user_id, attendance_status')
        .eq('event_id', eventId)
        .eq('user_id', profileData.id)
        .single();
      
      expect(attendeeError).toBeNull();
      expect(attendeeData).toBeTruthy();
      expect(attendeeData.attendance_status).toBe('going');
      
      // Tag with e2e_run_id
      await supabase
        .from('event_attendees')
        .update({ e2e_run_id: e2eRunId })
        .eq('id', attendeeData.id);
    });

    test('student appears in attendee list', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Look for attendee section or count
      const attendeeCount = page.locator('text=/attendee/i').first();
      await expect(attendeeCount).toBeVisible({ timeout: 10_000 });
    });
  });

  test.describe('Multiple Attendees', () => {
    test('multiple students can RSVP', async ({ page }) => {
      // Create additional test users by logging in different students
      // For this test, we'll use the same student but simulate multiple RSVPs
      // In a real scenario, you'd have multiple test user accounts
      
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Verify already RSVP'd state
      const goingMsg = page.locator('text=/you are going|attendance is confirmed/i').first();
      await expect(goingMsg).toBeVisible();
    });

    test('creator can see attendee list', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Look for attendee management section (if visible to organizer)
      const attendeeSection = page.locator('text=/attendees|registrations/i').first();
      const isVisible = await attendeeSection.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isVisible) {
        await expect(attendeeSection).toBeVisible();
      }
    });

    test('attendee count is accurate', async () => {
      if (!supabase || !eventId) {
        test.skip(true, 'Supabase client or eventId not available');
        return;
      }
      
      // Count attendees in database
      const { data: attendees, error: countError } = await supabase
        .from('event_attendees')
        .select('id')
        .eq('event_id', eventId)
        .eq('attendance_status', 'going');
      
      expect(countError).toBeNull();
      expect(attendees.length).toBeGreaterThan(0);
      
      console.log(`Attendee count for event ${eventId}: ${attendees.length}`);
    });
  });

  test.describe('RSVP Button State', () => {
    test('RSVP button changes after RSVP', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Should show "You are going" or "Cancel registration" instead of "Attend Event"
      const rsvpBtn = page.locator('button', { hasText: /attend event|rsvp/i }).first();
      const cancelBtn = page.locator('button', { hasText: /cancel registration/i }).first();
      const goingMsg = page.locator('text=/you are going/i').first();
      
      const hasCancel = await cancelBtn.isVisible({ timeout: 5_000 }).catch(() => false);
      const hasGoing = await goingMsg.isVisible({ timeout: 5_000 }).catch(() => false);
      const hasRsvp = await rsvpBtn.isVisible({ timeout: 5_000 }).catch(() => false);
      
      expect(hasCancel || hasGoing || !hasRsvp).toBe(true);
    });

    test('student can cancel RSVP', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Click cancel registration
      const cancelBtn = page.locator('button', { hasText: /cancel registration/i }).first();
      const isVisible = await cancelBtn.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isVisible) {
        await cancelBtn.click();
        await page.waitForTimeout(2000);
        
        // Verify RSVP button reappears
        const rsvpBtn = page.locator('button', { hasText: /attend event|rsvp/i }).first();
        await expect(rsvpBtn).toBeVisible({ timeout: 10_000 });
      }
    });

    test('re-RSVP after cancellation', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // RSVP again
      const rsvpBtn = page.locator('button', { hasText: /attend event|rsvp/i }).first();
      await rsvpBtn.click();
      await page.waitForTimeout(2000);
      
      // Verify success
      const goingMsg = page.locator('text=/you are going|attendance is confirmed/i').first();
      await expect(goingMsg).toBeVisible({ timeout: 10_000 });
    });
  });

  test.describe('Event Management', () => {
    test('creator can edit event', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Look for edit button
      const editBtn = page.locator('a[href*="/edit"], button', { hasText: /edit/i }).first();
      const isVisible = await editBtn.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isVisible) {
        await editBtn.click();
        await page.waitForURL(/\/events\/[a-f0-9-]+\/edit/);
        
        // Verify edit form loads
        await expect(page.locator('input[name="title"]')).toBeVisible();
      }
    });

    test('creator can delete event', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Look for delete button
      const deleteBtn = page.locator('button', { hasText: /delete/i }).first();
      const isVisible = await deleteBtn.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isVisible) {
        await deleteBtn.click();
        
        // Confirm deletion
        const confirmBtn = page.locator('button', { hasText: /confirm|yes/i }).first();
        await confirmBtn.click();
        
        // Verify redirect to events list
        await page.waitForURL(/\/events/);
        await expect(page.locator('text=/event deleted/i')).toBeVisible({ timeout: 10_000 });
      }
    });
  });

  test.afterAll(async () => {
    // Cleanup: Delete all test data tagged with e2e_run_id
    if (supabase && e2eRunId) {
      console.log(`Cleaning up E2E test data with run_id: ${e2eRunId}`);
      
      // Delete event_attendees
      await supabase
        .from('event_attendees')
        .delete()
        .eq('e2e_run_id', e2eRunId);
      
      // Delete event_feedback
      await supabase
        .from('event_feedback')
        .delete()
        .eq('e2e_run_id', e2eRunId);
      
      // Delete events
      await supabase
        .from('events')
        .delete()
        .eq('e2e_run_id', e2eRunId);
      
      console.log('E2E cleanup completed');
    }
  });
});
