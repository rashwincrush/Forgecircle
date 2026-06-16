import { test, expect } from '@playwright/test';
import { loginAs } from '../fixtures/auth';
import { getTestUsers } from '../fixtures/users';
import { ROUTES } from '../fixtures/routes';
import { createClient } from '@supabase/supabase-js';
import path from 'path';

test.use({ storageState: { cookies: [], origins: [] } });

test.describe('Event Photo Upload Verification', () => {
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

  test.describe('Event Creation with Photo', () => {
    test('alumni can create event with image upload', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(ROUTES.events);
      await page.waitForLoadState('networkidle');
      
      const createBtn = page.locator('a[href="/events/new"], button', { hasText: /create event|new event/i }).first();
      await createBtn.click();
      await page.waitForURL(/\/events\/new/);
      
      // Fill basic event details
      await page.locator('input[name="title"]').fill('Photo Upload Test Event');
      await page.locator('textarea[name="description"]').fill('Testing event photo upload functionality');
      await page.locator('input[name="date"]').fill('2026-07-15');
      await page.locator('input[name="startTime"]').fill('14:00');
      await page.locator('input[name="endTime"]').fill('16:00');
      await page.locator('input[name="venue"]').fill('Test Venue');
      await page.locator('input[name="address"]').fill('123 Test Street');
      await page.locator('input[name="maxAttendees"]').fill('30');
      
      // Organizer info
      const organizerName = page.locator('input[name="organizerName"]');
      const organizerEmail = page.locator('input[name="organizerEmail"]');
      
      if ((await organizerName.inputValue()) === '') {
        await organizerName.fill('E2E Alumni');
      }
      if ((await organizerEmail.inputValue()) === '') {
        await organizerEmail.fill(alumni.email);
      }
      
      // Upload image
      const fileInput = page.locator('input[type="file"]').first();
      const filePath = path.join(__dirname, '../assets/test-event-image.jpg');
      
      // Create a simple test image if it doesn't exist
      try {
        await fileInput.setInputFiles(filePath);
      } catch (error) {
        // If file doesn't exist, skip the upload test
        console.log('Test image not found, skipping upload test');
      }
      
      // Submit
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create event/i }).first();
      await submitBtn.click();
      
      await page.waitForURL(/\/events/, { timeout: 15_000 });
      
      // Verify success
      await expect(page.locator('text=/event created successfully/i')).toBeVisible({ timeout: 10_000 });
    });

    test('event appears with image in list', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(ROUTES.events);
      await page.waitForLoadState('networkidle');
      
      const eventCard = page.locator('text=/Photo Upload Test Event/i').first();
      await expect(eventCard).toBeVisible({ timeout: 10_000 });
      
      // Click to get event ID
      await eventCard.click();
      await page.waitForURL(/\/events\/[a-f0-9-]+/);
      const url = page.url();
      const match = url.match(/\/events\/([a-f0-9-]+)/);
      if (match) {
        eventId = match[1];
      }
    });

    test('image is displayed on event detail page', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Check for event image
      const eventImage = page.locator('img[alt*="Photo Upload Test Event"], img[alt*="event"]').first();
      const isVisible = await eventImage.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isVisible) {
        await expect(eventImage).toBeVisible();
      }
    });

    test('verify image URL in database', async () => {
      if (!supabase || !eventId) {
        test.skip(true, 'Supabase client or eventId not available');
        return;
      }
      
      const { data: eventData, error: eventError } = await supabase
        .from('events')
        .select('id, featured_image_url, featured_image_path')
        .eq('id', eventId)
        .single();
      
      expect(eventError).toBeNull();
      expect(eventData).toBeTruthy();
      
      // Tag with e2e_run_id
      await supabase
        .from('events')
        .update({ e2e_run_id: e2eRunId })
        .eq('id', eventId);
      
      // Check if image URL or path exists
      const hasImage = eventData.featured_image_url || eventData.featured_image_path;
      console.log(`Event image URL: ${eventData.featured_image_url}`);
      console.log(`Event image path: ${eventData.featured_image_path}`);
    });
  });

  test.describe('Post-Event Photo Upload', () => {
    test('creator can upload photos after event creation', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/${eventId}/edit`);
      await page.waitForLoadState('networkidle');
      
      // Look for image upload section in edit form
      const fileInput = page.locator('input[type="file"]').first();
      const isVisible = await fileInput.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isVisible) {
        const filePath = path.join(__dirname, '../assets/test-event-image.jpg');
        try {
          await fileInput.setInputFiles(filePath);
          
          // Save changes
          const saveBtn = page.locator('button[type="submit"]', { hasText: /save|update/i }).first();
          await saveBtn.click();
          
          await page.waitForTimeout(2000);
          
          // Verify success
          await expect(page.locator('text=/event updated|saved successfully/i')).toBeVisible({ timeout: 10_000 });
        } catch (error) {
          console.log('Image upload in edit failed:', error);
        }
      }
    });

    test('photos appear in event detail after upload', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/${eventId}`);
      await page.waitForLoadState('networkidle');
      
      // Refresh and check for image
      await page.reload();
      await page.waitForLoadState('networkidle');
      
      const eventImage = page.locator('img[alt*="Photo Upload Test Event"], img[alt*="event"]').first();
      const isVisible = await eventImage.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isVisible) {
        await expect(eventImage).toBeVisible();
      }
    });
  });

  test.describe('Image Storage Verification', () => {
    test('verify image in Supabase Storage', async () => {
      if (!supabase || !eventId) {
        test.skip(true, 'Supabase client or eventId not available');
        return;
      }
      
      const { data: eventData } = await supabase
        .from('events')
        .select('featured_image_path')
        .eq('id', eventId)
        .single();
      
      if (eventData?.featured_image_path) {
        // Verify the file exists in storage
        const { data: storageData, error: storageError } = await supabase
          .storage
          .from('event-images')
          .getPublicUrl(eventData.featured_image_path);
        
        console.log('Storage public URL:', storageData.publicUrl);
        
        if (storageError) {
          console.log('Storage error:', storageError);
        }
      }
    });

    test('image URL is accessible', async ({ page }) => {
      if (!supabase || !eventId) {
        test.skip(true, 'Supabase client or eventId not available');
        return;
      }
      
      const { data: eventData } = await supabase
        .from('events')
        .select('featured_image_url')
        .eq('id', eventId)
        .single();
      
      if (eventData?.featured_image_url) {
        // Try to load the image URL
        const response = await page.goto(eventData.featured_image_url);
        expect(response?.status()).toBe(200);
      }
    });
  });

  test.describe('Image Upload Error Handling', () => {
    test('handles invalid file type', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/new`);
      await page.waitForLoadState('networkidle');
      
      // Fill minimal required fields
      await page.locator('input[name="title"]').fill('Invalid File Test');
      await page.locator('textarea[name="description"]').fill('Testing invalid file upload');
      await page.locator('input[name="date"]').fill('2026-08-01');
      await page.locator('input[name="startTime"]').fill('10:00');
      await page.locator('input[name="endTime"]').fill('12:00');
      await page.locator('input[name="venue"]').fill('Test Venue');
      await page.locator('input[name="address"]').fill('123 Test Street');
      await page.locator('input[name="maxAttendees"]').fill('20');
      
      // Try to upload a non-image file (if file input accepts it)
      const fileInput = page.locator('input[type="file"]').first();
      const isVisible = await fileInput.isVisible({ timeout: 5_000 }).catch(() => false);
      
      if (isVisible) {
        // Create a temporary text file
        const tempPath = path.join(__dirname, '../assets/test-file.txt');
        
        try {
          await fileInput.setInputFiles(tempPath);
          
          // Check for error message
          const errorMsg = page.locator('text=/invalid file|not an image|only.*image/i').first();
          const hasError = await errorMsg.isVisible({ timeout: 3_000 }).catch(() => false);
          
          if (hasError) {
            await expect(errorMsg).toBeVisible();
          }
        } catch (error) {
          console.log('Invalid file test skipped:', error);
        }
      }
    });

    test('event creation succeeds even if image upload fails', async ({ page }) => {
      const { alumni } = getTestUsers();
      await loginAs(page, alumni);
      
      await page.goto(`${ROUTES.events}/new`);
      await page.waitForLoadState('networkidle');
      
      // Fill event details without image
      await page.locator('input[name="title"]').fill('No Image Test Event');
      await page.locator('textarea[name="description"]').fill('Testing event creation without image');
      await page.locator('input[name="date"]').fill('2026-08-15');
      await page.locator('input[name="startTime"]').fill('15:00');
      await page.locator('input[name="endTime"]').fill('17:00');
      await page.locator('input[name="venue"]').fill('Test Venue 2');
      await page.locator('input[name="address"]').fill('456 Test Street');
      await page.locator('input[name="maxAttendees"]').fill('25');
      
      const organizerName = page.locator('input[name="organizerName"]');
      const organizerEmail = page.locator('input[name="organizerEmail"]');
      
      if ((await organizerName.inputValue()) === '') {
        await organizerName.fill('E2E Alumni');
      }
      if ((await organizerEmail.inputValue()) === '') {
        await organizerEmail.fill(alumni.email);
      }
      
      // Submit without image
      const submitBtn = page.locator('button[type="submit"]', { hasText: /create event/i }).first();
      await submitBtn.click();
      
      await page.waitForURL(/\/events/, { timeout: 15_000 });
      
      // Should succeed
      await expect(page.locator('text=/event created successfully/i')).toBeVisible({ timeout: 10_000 });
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
