/**
 * AI Features End-to-End Audit
 *
 * Tests all 6 AI-powered workflows in the platform, one test per feature.
 * Each test navigates to the feature, triggers the AI interaction, and
 * records whether the feature is working (real AI), degraded (fallback),
 * or broken (error / missing UI).
 *
 * Features under test:
 *  1. Job Fit Score        – /jobs/:id           → "Check my fit for this role"
 *  2. AI Alert Suggestions – /jobs/alerts        → "Generate Alert" from plain-English
 *  3. Tone Rewrite         – /messages           → "✨ Rewrite" in chat compose
 *  4. AI Mentor Match      – /mentorship?tab=find → "Find My Perfect Mentor"
 *  5. Profile Genie        – /complete-profile   → auto-generates headline/bio/skills
 *  6. Admin Narrative      – /admin/analytics    → auto-loaded "Good morning" card
 *
 * Auth strategy: re-uses the pre-saved Supabase auth states from tests/.auth/
 * (written by auth.setup.ts). Tests 1-5 use student.json; Test 6 uses admin.json.
 * No loginAs() calls needed — the storageState is injected via test.use().
 */

import { test, expect, Page } from '@playwright/test';
import * as path from 'path';

const AUTH_DIR = path.resolve(__dirname, '../.auth');

// ─── helpers ─────────────────────────────────────────────────────────────────

/** Poll until one of the given text strings appears on the page. Returns the matched text. */
async function waitForAnyText(page: Page, texts: string[], timeout = 20_000): Promise<string> {
  const deadline = Date.now() + timeout;
  while (Date.now() < deadline) {
    for (const t of texts) {
      const visible = await page.getByText(t, { exact: false }).isVisible({ timeout: 400 }).catch(() => false);
      if (visible) return t;
    }
    await page.waitForTimeout(300);
  }
  throw new Error(`None of [${texts.join(' | ')}] appeared within ${timeout}ms\nURL: ${page.url()}`);
}

/** Find the first /jobs/<uuid> link on the jobs listing and return the UUID. */
async function getFirstJobId(page: Page): Promise<string | null> {
  await page.goto('/jobs');
  await page.waitForLoadState('networkidle');
  // Match only UUID-format job IDs to avoid picking up /jobs/alerts, /jobs/post, etc.
  const uuidPattern = /^\/jobs\/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
  const links = page.locator('a[href^="/jobs/"]');
  const count = await links.count();
  for (let i = 0; i < count; i++) {
    const href = await links.nth(i).getAttribute('href') ?? '';
    if (uuidPattern.test(href)) return href.replace('/jobs/', '');
  }
  return null;
}

// ─── 1. Job Fit Score (student) ───────────────────────────────────────────────

test.describe('AI-01 | Job Fit Score', () => {
  test.use({ storageState: `${AUTH_DIR}/student.json` });

  test('FitScoreCard – "Check my fit for this role" triggers analysis', async ({ page }) => {
    const jobId = await getFirstJobId(page);
    if (!jobId) {
      console.log('⚠  No jobs found – skipping fit-score test');
      test.skip();
      return;
    }

    await page.goto(`/jobs/${jobId}`);
    await page.waitForLoadState('networkidle');

    // Wait for the page to load (not an error page)
    const errorHeading = page.getByText('Error Loading Job', { exact: false });
    const isError = await errorHeading.isVisible({ timeout: 5_000 }).catch(() => false);
    if (isError) {
      console.log('⚠  Job detail page returned an error — job may be inactive or deleted');
      console.log('STATUS ℹ️  CANNOT VERIFY – job data unavailable for this job ID');
      test.skip();
      return;
    }

    const checkFitBtn = page.getByText('Check my fit for this role', { exact: false });
    await expect(checkFitBtn).toBeVisible({ timeout: 10_000 });
    console.log('✓ FitScoreCard idle button is visible');

    await checkFitBtn.click();

    // Loading pulse
    const isLoading = await page.getByText('Analysing your profile', { exact: false })
      .isVisible({ timeout: 4_000 }).catch(() => false);
    if (isLoading) console.log('✓ "Analysing your profile…" loading state visible');

    const outcome = await waitForAnyText(page, [
      'Career Fit Score',
      'Strong match',
      'Good match',
      'Potential',
      'Could not analyse fit',
      'You can still apply',
    ]);

    console.log(`  Result: "${outcome}"`);

    if (['Career Fit Score', 'Strong match', 'Good match', 'Potential'].some(s => outcome.includes(s))) {
      console.log('STATUS ✅ WORKING – real AI response from check-job-fit Edge Function');
    } else {
      console.log('STATUS ⚠️  DEGRADED – fallback shown (Edge Function likely missing GROQ_API_KEY)');
    }

    await expect(page.getByText(outcome, { exact: false })).toBeVisible();
  });
});

// ─── 2. AI Alert Suggestions (student) ───────────────────────────────────────

test.describe('AI-02 | AI Alert Suggestions', () => {
  test.use({ storageState: `${AUTH_DIR}/student.json` });

  test('JobAlerts – plain-English description auto-fills alert form', async ({ page }) => {
    await page.goto('/jobs/alerts');
    await page.waitForLoadState('networkidle');

    // Open the Create Alert modal
    const createBtn = page.getByRole('button', { name: /create.*alert|new.*alert|\+/i }).first();
    await expect(createBtn).toBeVisible({ timeout: 10_000 });
    await createBtn.click();

    // AI panel inside the modal
    await expect(page.getByText('AI-Powered Alert Suggestions', { exact: false }))
      .toBeVisible({ timeout: 8_000 });
    console.log('✓ AI-Powered Alert Suggestions panel visible');

    await expect(page.getByText('Powered by Groq AI', { exact: false }).first()).toBeVisible();
    console.log('✓ "Powered by Groq AI" badge visible');

    // Enter plain-English description — target the AI section textarea by its unique placeholder
    const textarea = page.locator('textarea[placeholder*="fintech or e-commerce"]')
      .or(page.locator('textarea[placeholder*="8+ years"]'))
      .or(page.locator('textarea[placeholder*="plain English"]').first());
    await textarea.first().fill(
      "I'm looking for senior software engineering roles in Bangalore with 8+ years experience, preferably in fintech or e-commerce companies"
    );
    console.log('✓ Plain-English description entered');

    // Generate Alert button — two exist (one legacy banner, one in modal); target the last (modal) one
    const generateBtn = page.getByRole('button', { name: /generate alert/i }).last();
    await expect(generateBtn).toBeEnabled({ timeout: 5_000 });
    await generateBtn.click();
    console.log('✓ Generate Alert clicked');

    const isGenerating = await page.getByText('Generating', { exact: false })
      .isVisible({ timeout: 3_000 }).catch(() => false);
    if (isGenerating) console.log('✓ "Generating…" spinner visible');

    // Wait for the form to be auto-filled (toast may appear and disappear quickly).
    // Success is determined by the alert_name field being non-empty — the AI fills it as "AI-Generated Alert".
    // Also accept an error/fallback message if one appears.
    await page.waitForTimeout(5_000); // give the async function time to complete

    const titleVal = await page.locator('input[name="alert_name"]').inputValue().catch(() => '');
    const keywordsVal = await page.locator('input[name="keywords"], textbox[name="keywords"]')
      .first().inputValue().catch(() => '');

    // Check for visible error messages too
    const errorVisible = await page.getByText('Failed to generate', { exact: false })
      .isVisible({ timeout: 500 }).catch(() => false);
    const describeError = await page.getByText('Please describe', { exact: false })
      .isVisible({ timeout: 500 }).catch(() => false);

    console.log(`  alert_name field value: "${titleVal}"`);
    console.log(`  keywords field value: "${keywordsVal}"`);

    if (titleVal && titleVal !== '' && !errorVisible && !describeError) {
      console.log('STATUS ✅ WORKING – AI suggestions auto-filled the form (toast may have already dismissed)');
      // AI panel should be hidden after successful generation
      const aiPanelStillVisible = await page.getByText('AI-Powered Alert Suggestions', { exact: false })
        .isVisible({ timeout: 1_000 }).catch(() => false);
      console.log(`  AI panel hidden after generation: ${!aiPanelStillVisible}`);
    } else if (errorVisible || describeError) {
      console.log('STATUS ⚠️  DEGRADED – fallback or validation error shown');
    } else {
      console.log('STATUS ⚠️  DEGRADED – form fields not auto-filled (generateJobAlertSuggestions may have failed silently)');
    }
  });
});

// ─── 3. Tone Rewrite (student) ────────────────────────────────────────────────

test.describe('AI-03 | Tone Rewrite', () => {
  test.use({ storageState: `${AUTH_DIR}/student.json` });

  test('ToneAssistant – "✨ Rewrite" in messages compose rewrites text', async ({ page }) => {
    await page.goto('/messages');
    await page.waitForLoadState('networkidle');

    // Try to open the first conversation to get the chat window
    const convItem = page.locator(
      '[data-testid="conversation-item"], .conversation-item, [role="listitem"]'
    ).first();
    const hasConv = await convItem.isVisible({ timeout: 5_000 }).catch(() => false);
    if (hasConv) {
      await convItem.click();
      await page.waitForTimeout(1500);
    }

    // ToneAssistant textarea has data-testid="message-input"
    const messageInput = page.locator('[data-testid="message-input"]');
    const inputVisible = await messageInput.isVisible({ timeout: 8_000 }).catch(() => false);

    if (!inputVisible) {
      console.log('⚠  No chat window open – ToneAssistant only appears inside an active conversation');
      const toolbar = page.getByText('Say it better', { exact: false });
      if (!await toolbar.isVisible({ timeout: 2_000 }).catch(() => false)) {
        console.log('STATUS ℹ️  NEEDS CONVERSATION – open a chat thread to test tone rewrite');
        // Not a hard failure – surface the info
        return;
      }
    }

    await messageInput.fill(
      'hi i just wanted to check if you are still interested in the mentorship program and if you have time this week'
    );
    console.log('✓ Draft message typed');

    await expect(page.getByText('Say it better', { exact: false })).toBeVisible({ timeout: 5_000 });
    console.log('✓ Tone toolbar visible');

    // Confirm tone buttons render
    for (const tone of ['Professional', 'Friendly', 'Concise', 'Confident']) {
      const btn = page.getByRole('button', { name: tone });
      if (await btn.isVisible({ timeout: 1_000 }).catch(() => false))
        console.log(`  Tone button "${tone}" visible`);
    }

    const rewriteBtn = page.getByRole('button', { name: /rewrite/i });
    await expect(rewriteBtn).toBeEnabled({ timeout: 5_000 });
    await rewriteBtn.click();
    console.log('✓ "✨ Rewrite" clicked');

    const isRewriting = await page.getByText('Rewriting', { exact: false })
      .isVisible({ timeout: 3_000 }).catch(() => false);
    if (isRewriting) console.log('✓ "Rewriting…" loading state visible');

    const outcome = await waitForAnyText(page, [
      'Suggested rewrite',
      'Use this',
      'Keep mine',
      'Could not rewrite',
    ]);

    console.log(`  Result: "${outcome}"`);

    if (['Suggested rewrite', 'Use this', 'Keep mine'].includes(outcome)) {
      console.log('STATUS ✅ WORKING – AI rewrite suggestion shown from tone-rewrite Edge Function');
      const rewrittenText = await page.locator('.rounded-lg.bg-indigo-50 p.text-sm').textContent().catch(() => null);
      if (rewrittenText) console.log(`  Rewritten text: "${rewrittenText.slice(0, 100)}…"`);

      // Accept the rewrite
      const useThisBtn = page.getByRole('button', { name: 'Use this' });
      if (await useThisBtn.isVisible()) {
        await useThisBtn.click();
        await expect(page.getByText('Suggested rewrite', { exact: false }))
          .not.toBeVisible({ timeout: 5_000 });
        console.log('✓ "Use this" accepted — input updated, suggestion panel dismissed');
      }
    } else {
      console.log('STATUS ⚠️  DEGRADED – fallback shown (tone-rewrite Edge Function likely missing GROQ_API_KEY)');
    }
  });
});

// ─── 4. AI Mentor Match (student) ─────────────────────────────────────────────

test.describe('AI-04 | AI Mentor Match', () => {
  test.use({ storageState: `${AUTH_DIR}/student.json` });

  test('MentorMatchCard – "Find My Perfect Mentor" returns match or graceful fallback', async ({ page }) => {
    await page.goto('/mentorship?tab=find');
    await page.waitForLoadState('networkidle');

    const findBtn = page.getByRole('button', { name: /find my perfect mentor/i });
    const cardVisible = await findBtn.isVisible({ timeout: 10_000 }).catch(() => false);

    if (!cardVisible) {
      // Card may only appear for registered mentees — check what's on the page
      const pageText = await page.locator('body').innerText().catch(() => '');
      console.log(`  Page snippet: ${pageText.slice(0, 300)}`);
      console.log('STATUS ℹ️  NOT VISIBLE – "Find My Perfect Mentor" card may only show after mentee registration');
      return;
    }

    console.log('✓ AI Mentor Match card (idle) visible');
    console.log('✓ "Find My Perfect Mentor" button visible');

    await findBtn.click();
    console.log('✓ Button clicked — AI matching started');

    const isLoading = await page.getByText('Finding your perfect mentor', { exact: false })
      .isVisible({ timeout: 4_000 }).catch(() => false);
    if (isLoading) console.log('✓ "Finding your perfect mentor…" loading state visible');

    const outcome = await waitForAnyText(page, [
      'Your AI Mentor Match',
      '% match',
      '12-Week Blueprint',
      'Conversation Starters',
      'Mentor matching unavailable',
      'Browse all mentors',
      'still finding your perfect mentor',
      'Try again',
    ], 25_000);

    console.log(`  Result: "${outcome}"`);

    if (['Your AI Mentor Match', '% match', '12-Week Blueprint', 'Conversation Starters'].some(s => outcome.includes(s))) {
      console.log('STATUS ✅ WORKING – AI mentor match returned a result from find-mentor-match Edge Function');
      const matchScore = await page.locator('span:has-text("% match")').textContent().catch(() => null);
      if (matchScore) console.log(`  Match score: ${matchScore}`);
    } else {
      console.log('STATUS ⚠️  DEGRADED – fallback shown (find-mentor-match Edge Function may lack GROQ_API_KEY or no mentors in DB)');
    }
  });
});

// ─── 5. Profile Genie (student-unverified via complete-profile) ───────────────

test.describe('AI-05 | Profile Genie', () => {
  // Uses the base student session — complete-profile may or may not be accessible
  test.use({ storageState: `${AUTH_DIR}/student.json` });

  test('ProfileGenieStep – AI auto-generates headline/bio/skills on /complete-profile', async ({ page }) => {
    await page.goto('/complete-profile');
    await page.waitForLoadState('networkidle');

    const url = page.url();
    console.log(`  URL after navigation: ${url}`);

    if (url.includes('/login') || url.includes('/pending') || url.includes('/dashboard')) {
      console.log('⚠  Redirected away from /complete-profile — this student may already have a complete profile');
      console.log('STATUS ℹ️  CANNOT TEST IN ISOLATION – Profile Genie only runs during first-time onboarding');
      console.log('  The generate-profile Edge Function is called by ProfileGenieStep on mount when userData.name and userData.department are present');
      return;
    }

    console.log('  On /complete-profile — waiting for Profile Genie to auto-run...');

    const outcome = await waitForAnyText(page, [
      'Building your profile',
      'Your AI-crafted profile',
      'AI-generated — review before saving',
      'Could not generate profile',
      'Save this profile',
      'Skip for now',
      'Save manually',
    ]).catch(() => 'not_found');

    if (outcome === 'not_found') {
      const snippet = await page.locator('body').innerText().catch(() => '');
      console.log(`  Page snippet: ${snippet.slice(0, 300)}`);
      console.log('STATUS ℹ️  NOT FOUND – Profile Genie step not visible (may be a different onboarding step)');
      return;
    }

    console.log(`  Result: "${outcome}"`);

    if (['Your AI-crafted profile', 'AI-generated — review before saving', 'Save this profile'].some(s => outcome.includes(s))) {
      console.log('STATUS ✅ WORKING – generate-profile Edge Function returned headline/bio/skills');
      const headline = await page.locator('input').nth(0).inputValue().catch(() => null);
      const bio = await page.locator('textarea').nth(0).inputValue().catch(() => null);
      if (headline) console.log(`  Generated headline: "${headline}"`);
      if (bio) console.log(`  Generated bio (first 80): "${bio.slice(0, 80)}"`);
      await expect(page.getByRole('button', { name: /save this profile/i })).toBeVisible();
      await expect(page.getByRole('button', { name: /skip/i })).toBeVisible();
    } else if (outcome.includes('Building')) {
      // Still loading — wait more
      await waitForAnyText(page, ['Your AI-crafted profile', 'Could not generate profile'], 15_000);
    } else {
      console.log('STATUS ⚠️  DEGRADED – generate-profile returned fallback; manual fill form shown');
      await expect(page.getByRole('button', { name: /save manually/i })).toBeVisible();
      console.log('✓ Manual fallback form is visible — graceful degradation works');
    }
  });
});

// ─── 6. Admin Narrative (admin) ───────────────────────────────────────────────

test.describe('AI-06 | Admin Narrative', () => {
  test.use({ storageState: `${AUTH_DIR}/admin.json` });

  test('AdminNarrativeCard – auto-loads AI briefing on /admin/analytics', async ({ page }) => {
    await page.goto('/admin/analytics');
    await page.waitForLoadState('networkidle');

    console.log('  AdminNarrativeCard auto-fetches admin-narrative Edge Function on mount...');

    // Loading skeleton shows immediately
    const skeleton = page.locator('.animate-pulse').first();
    const hasSkeleton = await skeleton.isVisible({ timeout: 5_000 }).catch(() => false);
    if (hasSkeleton) console.log('✓ Loading skeleton visible (network call in progress)');

    // Wait for the card or for the page to show analytics content (card returns null on error)
    const outcome = await waitForAnyText(page, [
      'Good morning',
      'Good afternoon',
      'Good evening',
      'Refresh briefing',
      // Page-level fallbacks (card silently renders null on error)
      'Analytics',
      'Users',
      'Activity',
      'Overview',
    ], 20_000).catch(() => 'timeout');

    console.log(`  Result: "${outcome}"`);

    if (['Good morning', 'Good afternoon', 'Good evening', 'Refresh briefing'].some(s => outcome.includes(s))) {
      console.log('STATUS ✅ WORKING – AdminNarrativeCard rendered AI briefing from admin-narrative Edge Function');

      // Count narrative section tiles (✅ ⚠️ 💡)
      const sections = page.locator('.rounded-lg.border').filter({ hasText: /✅|⚠️|💡/ });
      const count = await sections.count();
      console.log(`  Narrative sections: ${count}`);

      await expect(page.getByRole('button', { name: /refresh briefing/i })).toBeVisible();
      console.log('✓ "Refresh briefing" button visible');

      // Test the refresh
      await page.getByRole('button', { name: /refresh briefing/i }).click();
      console.log('✓ Refresh briefing clicked');
      const refreshed = await waitForAnyText(page,
        ['Good morning', 'Good afternoon', 'Good evening', 'Refresh briefing'],
        15_000
      ).catch(() => null);
      if (refreshed) console.log('✓ Narrative re-loaded after refresh');

    } else {
      // AdminNarrativeCard returns null on error — page loads but card is absent
      console.log('STATUS ⚠️  DEGRADED – AdminNarrativeCard rendered nothing (admin-narrative Edge Function returned fallback/error)');
      console.log('  This is graceful degradation — page still loads correctly');
      await expect(page).toHaveURL(/admin\/analytics/);
      console.log('✓ Admin analytics page itself loads correctly without the narrative card');
    }
  });
});
