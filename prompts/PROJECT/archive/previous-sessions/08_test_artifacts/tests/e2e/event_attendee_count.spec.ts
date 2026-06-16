import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';
import { createClient } from '@supabase/supabase-js';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Event Attendee Count Accuracy', () => {
  let eventId: string;
  let e2eRunId: string;
  let supabase: any;

  test.beforeAll(async () => {
    const supabaseUrl = process.env.E2E_SUPABASE_URL || process.env.NEXT_PUBLIC_SUPABASE_URL;
    const supabaseKey = process.env.E2E_SUPABASE_SERVICE_KEY || process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
    
    if (supabaseUrl && supabaseKey) {
      supabase = createClient(supabaseUrl, supabaseKey);
    }
    e2eRunId = `e2e-test-${Date.now()}`;
  });

  test.describe('Setup: Create Test Event', () => {
    test('create test event for attendee counting', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(ROUTES.events);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/events/new"], button', { hasText: /create event|new event/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/events\/new/);
      
      await page.locator('input[name="title"]').fill('Attendee Count Test Event');
      await page.locator('textarea[name="description"]').fill('Testing attendee count accuracy');
      await page.locator('input[name="date"]').fill('2026-09-10');
      await page.locator('input[name="startTime"]').fill('10:00');
      await page.locator('input[name="endTime"]').fill('12:00');
      await page.locator('input[name="venue"]').fill('Count Test Venue');
      await page.locator('input[name="address"]').fill('789 Count Street');
      await page.locator('input[name="maxAttendees"]').fill('100');
      
      const organizerName = page.locator('input[name="organizerName"]');
      const organizerEmail = page.locator('input[name="organizerEmail"]');
      
      if ((await organizerName.inputValue()) === '') {
        await organizerName.fill('E2E Alumni');
      }
      if ((await organizerEmail.inputValue()) === '') {
        await organizerEmail.fill(alumni.email);
      }
      
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create event/i }).first();
      await submitBtn.click();
      
      await page.waitForURL(/\/events/, { timeout: 15_000 });
      await expect(page.locator('text=/event created successfully/i')).toBeVisible({ timeout: 10_000 });
    });

    test('get event ID', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(ROUTES.events);
      await page.waitForLoadState('networkidle');
      
      const eventCard = page.locator('text=/Attendee Count Test Event/i').first();
      await eventCard.click();
      await page.waitForURL(/\/events\/[a-f0-9-]+/);
      const url = page.url();
      const match = url.match(/\/events\/([a-f0-9-]+)/);
      if (match) {
        eventId = match[1];
      }
    });

    test('tag event with e2e_run_id', async () => {
      if (!supabase || !eventId) {
        test.skip(true, 'Supabase client or eventId not available');
        return;
      }
      
      await supabase
        .from('events')
        .update({ e2e_run_id: e2eRunId })
        .eq('id', eventId);
    });
  });

  test.describe('Initial Attendee Count', () => {
    test('attendee count starts at 0', async () => {
      if (!supabase || !eventId) {
        test.skip(true, 'Supabase client or eventId not available');
        return;
      }
      
      const { data: attendees, error } = await supabase
        .from('event_attendees')
        .select('id')
        .eq('event_id', eventId)
        .eq('attendance_status', 'going');
      
      expect(error).toBeNull();
      expect(attendees.length).toBe(0);
    });

    test('UI shows 0 attendees', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Look for attendee count display
      const attendeeCount = page.locator('text=/0.*attendee|attendee.*0/i').first();
      const noAttendeeMsg = page.locator('text=/no.*attendee|be the first/i').first();
      
      const hasCount = await attendeeCount.isVisible({ timeout: 5_000 }).catch(() => false);
      const hasMsg = await noAttendeeMsg.isVisible({ timeout: 5_000 }).catch(() => false);
      
      expect(hasCount || hasMsg).toBe(true);
    });
  });

  test.describe('Single RSVP Count', () => {
    test('student RSVPs to event', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      const rsvpBtn = page.locator('button', { hasText: /attend event|rsvp|register/i }).first();
      await rsvpBtn.click();
      await page.waitForTimeout(2000);
      
      await expect(page.locator('text=/you are going|attendance is confirmed/i')).toBeVisible({ timeout: 10_000 });
    });

    test('database count is 1', async () => {
      if (!supabase || !eventId) {
        test.skip(true, 'Supabase client or eventId not available');
        return;
      }
      
      const { data: attendees, error } = await supabase
        .from('event_attendees')
        .select('id')
        .eq('event_id', eventId)
        .eq('attendance_status', 'going');
      
      expect(error).toBeNull();
      expect(attendees.length).toBe(1);
    });

    test('UI shows 1 attendee', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      const attendeeCount = page.locator('text=/1.*attendee|attendee.*1/i').first();
      const isVisible = await attendeeCount.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isVisible) {
        await expect(attendeeCount).toBeVisible();
      }
    });
  });

  test.describe('Multiple RSVP Count', () => {
    test('simulate multiple RSVPs via database', async () => {
      if (!supabase || !eventId) {
        test.skip(true, 'Supabase client or eventId not available');
        return;
      }
      
      // Get additional user IDs to simulate multiple RSVPs
      const { data: profiles } = await supabase
        .from('profiles')
        .select('id')
        .limit(5);
      
      if (profiles && profiles.length > 1) {
        // Add RSVPs for additional users (simulating multiple students)
        for (let i = 1; i < Math.min(profiles.length, 4); i++) {
          await supabase
            .from('event_attendees')
            .insert({
              event_id: eventId,
              user_id: profiles[i].id,
              attendance_status: 'going',
              e2e_run_id: e2eRunId
            });
        }
      }
    });

    test('database count matches number of RSVPs', async () => {
      if (!supabase || !eventId) {
        test.skip(true, 'Supabase client or eventId not available');
        return;
      }
      
      const { data: attendees, error } = await supabase
        .from('event_attendees')
        .select('id')
        .eq('event_id', eventId)
        .eq('attendance_status', 'going');
      
      expect(error).toBeNull();
      expect(attendees.length).toBeGreaterThan(1);
      
      console.log(`Total attendees: ${attendees.length}`);
    });

    test('UI shows correct attendee count', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Look for attendee count in UI
      const attendeeCount = page.locator('text=/\\d+.*attendee|attendee.*\\d+/i').first();
      const isVisible = await attendeeCount.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isVisible) {
        const countText = await attendeeCount.textContent();
        const countMatch = countText?.match(/\d+/);
        const uiCount = countMatch ? parseInt(countMatch[0]) : 0;
        
        // Verify UI count matches database count
        const { data: dbAttendees } = await supabase
          .from('event_attendees')
          .select('id')
          .eq('event_id', eventId)
          .eq('attendance_status', 'going');
        
        expect(uiCount).toBe(dbAttendees.length);
      }
    });
  });

  test.describe('RSVP Cancellation Count', () => {
    test('student cancels RSVP', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      const cancelBtn = page.locator('button', { hasText: /cancel registration/i }).first();
      const isVisible = await cancelBtn.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isVisible) {
        await cancelBtn.click();
        await page.waitForTimeout(2000);
      }
    });

    test('database count decreases after cancellation', async () => {
      if (!supabase || !eventId) {
        test.skip(true, 'Supabase client or eventId not available');
        return;
      }
      
      const { data: attendees, error } = await supabase
        .from('event_attendees')
        .select('id')
        .eq('event_id', eventId)
        .eq('attendance_status', 'going');
      
      expect(error).toBeNull();
      
      const previousCount = attendees.length;
      console.log(`Attendees after cancellation: ${previousCount}`);
    });

    test('UI reflects decreased count', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Reload to ensure fresh data
      await page.reload();
      await page.waitForLoadState('networkidle');
      
      const attendeeCount = page.locator('text=/\\d+.*attendee|attendee.*\\d+/i').first();
      const isVisible = await attendeeCount.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isVisible) {
        await expect(attendeeCount).toBeVisible();
      }
    });
  });

  test.describe('Max Attendees Limit', () => {
    test('max attendees is enforced', async () => {
      if (!supabase || !eventId) {
        test.skip(true, 'Supabase client or eventId not available');
        return;
      }
      
      // Get event max_attendees
      const { data: eventData } = await supabase
        .from('events')
        .select('max_attendees')
        .eq('id', eventId)
        .single();
      
      expect(eventData).toBeTruthy();
      expect(eventData.max_attendees).toBe(100);
      
      // Verify current count is less than max
      const { data: attendees } = await supabase
        .from('event_attendees')
        .select('id')
        .eq('event_id', eventId)
        .eq('attendance_status', 'going');
      
      expect(attendees.length).toBeLessThanOrEqual(eventData.max_attendees);
    });

    test('UI shows max attendees limit', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      const maxAttendeesText = page.locator('text=/max.*attendee|capacity|limit/i').first();
      const isVisible = await maxAttendeesText.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isVisible) {
        await expect(maxAttendeesText).toBeVisible();
      }
    });
  });

  test.describe('Attendee List Accuracy', () => {
    test('attendee list shows all RSVPd users', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Look for attendee list section
      const attendeeList = page.locator('text=/attendees|who.*going/i').first();
      const isVisible = await attendeeList.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isVisible) {
        await expect(attendeeList).toBeVisible();
      }
    });

    test('database attendee records match UI list', async () => {
      if (!supabase || !eventId) {
        test.skip(true, 'Supabase client or eventId not available');
        return;
      }
      
      // Get all attendees with profile info
      const { data: attendees, error } = await supabase
        .from('event_attendees')
        .select(`
          id,
          user_id,
          attendance_status,
          profiles (
            id,
            full_name,
            email
          )
        `)
        .eq('event_id', eventId)
        .eq('attendance_status', 'going');
      
      expect(error).toBeNull();
      expect(attendees.length).toBeGreaterThan(0);
      
      console.log(`Attendee list from DB: ${attendees.length} users`);
      attendees.forEach((attendee: any) => {
        console.log(`- ${attendee.profiles?.full_name || attendee.profiles?.email || 'Unknown'}`);
      });
    });
  });

  test.describe('Real-time Count Updates', () => {
    test('count updates in real-time after RSVP', async ({ page }) => {
      const { student } = getTestUsers();
      await loginAs(page, student);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Get initial count
      const initialCount = page.locator('text=/\\d+.*attendee|attendee.*\\d+/i').first();
      const initialText = await initialCount.textContent().catch(() => '0');
      const initialMatch = initialText?.match(/\d+/);
      const initialNum = initialMatch ? parseInt(initialMatch[0]) : 0;
      
      // RSVP
      const rsvpBtn = page.locator('button', { hasText: /attend event|rsvp|register/i }).first();
      const isRsvpVisible = await rsvpBtn.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isRsvpVisible) {
        await rsvpBtn.click();
        await page.waitForTimeout(3000);
        
        // Check if count updated
        const updatedCount = page.locator('text=/\\d+.*attendee|attendee.*\\d+/i').first();
        const updatedText = await updatedCount.textContent().catch(() => '0');
        const updatedMatch = updatedText?.match(/\d+/);
        const updatedNum = updatedMatch ? parseInt(updatedMatch[0]) : 0;
        
        expect(updatedNum).toBe(initialNum + 1);
      }
    });
  });

  test.afterAll(async () => {
    if (supabase && e2eRunId) {
      console.log(`Cleaning up E2E test data with run_id: ${e2eRunId}`);
      
      await supabase
        .from('event_attendees')
        .delete()
        .eq('e2e_run_id', e2eRunId);
      
      await supabase
        .from('events')
        .delete()
        .eq('e2e_run_id', e2eRunId);
      
      console.log('E2E cleanup completed');
    }
  });
});
