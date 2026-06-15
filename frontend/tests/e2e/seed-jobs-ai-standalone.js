/**
 * Standalone script: Post a job using AI Job Suggestion feature
 * Run: node tests/e2e/seed-jobs-ai-standalone.js
 */

const { chromium } = require('playwright');

const BASE_URL = 'http://localhost:3001';
const EMPLOYER_EMAIL = process.env.EMPLOYER_TEST_EMAIL || 'forgeash83@gmail.com';
const EMPLOYER_PASSWORD = process.env.EMPLOYER_TEST_PASSWORD || 'Ashwin@12345';

const RAW_JOB_DESCRIPTION = `
We are hiring a Senior Machine Learning Engineer to join our AI Platform team at Freshworks.

Location: Chennai, India (Hybrid - 3 days in office)
Job Type: Full-time
Experience: 5+ years

About the role:
You will design and build ML infrastructure that powers our customer support AI, Freddy AI. 
This includes training LLMs, building RAG pipelines, and deploying models to production at scale.

Responsibilities:
- Design and implement ML pipelines for training, fine-tuning, and deploying large language models
- Build real-time inference systems handling 10M+ requests per day
- Collaborate with product and research teams to ship AI-powered features
- Mentor junior engineers and conduct code reviews
- Write technical documentation and present at internal tech talks

Requirements:
- 5+ years of experience in Machine Learning or AI Engineering
- Strong Python programming and experience with PyTorch or TensorFlow
- Experience with LLMs, transformers, and fine-tuning (LoRA, QLoRA)
- Familiarity with MLOps tools: Kubeflow, MLflow, Weights & Biases
- Understanding of distributed training and GPU clusters
- BS/MS in Computer Science, Mathematics, or related field

Nice to have:
- Publications at NeurIPS, ICML, or ACL
- Experience with multimodal models (vision + language)
- Contributions to open-source ML projects

Salary: INR 35,00,000 - 55,00,000 per annum + ESOPs

Application deadline: 15 July 2026
Contact: careers-ml@freshworks.com
Hiring Manager: Priya Sundaram
Phone: +91 44 4567 8901
`;

(async () => {
  console.log('🚀 Starting browser for AI job posting...');
  const browser = await chromium.launch({ headless: false, slowMo: 120 });
  const context = await browser.newContext({ viewport: { width: 1280, height: 900 } });
  const page = await context.newPage();

  try {
    // ── Login ──
    console.log(`🔐 Logging in as ${EMPLOYER_EMAIL}...`);
    await page.goto(`${BASE_URL}/login?test-mode=1`);
    await page.locator('input[type="email"]').first().waitFor({ state: 'visible', timeout: 15000 });
    await page.locator('input[type="email"]').first().fill(EMPLOYER_EMAIL);
    await page.locator('input[type="password"]').first().fill(EMPLOYER_PASSWORD);
    await page.locator('button[type="submit"]').first().click();
    await page.waitForURL((url) => !url.pathname.includes('login'), { timeout: 15000 });
    console.log('   Logged in successfully');

    // ── Navigate to Post Job ──
    console.log('\n📋 Navigating to Post Job page...');
    await page.goto(`${BASE_URL}/jobs/post`);

    // Select "Complete Job Form"
    await page.locator('text=Complete Job Form').waitFor({ state: 'visible', timeout: 15000 });
    await page.locator('text=Complete Job Form').click();
    console.log('   Selected "Complete Job Form"');

    // ── Paste job description into AI textarea ──
    console.log('\n🤖 Pasting job description into AI Job Post Assistant...');
    // The AI textarea is the multiline TextField inside the AI card
    await page.locator('.MuiCard-root textarea').first().waitFor({ state: 'visible', timeout: 10000 });
    await page.locator('.MuiCard-root textarea').first().fill(RAW_JOB_DESCRIPTION.trim());
    console.log('   Job description pasted');

    // ── Click "Extract & Improve" ──
    console.log('\n⏳ Clicking "Extract & Improve" (calling AI)...');
    const extractBtn = page.locator('button:has-text("Extract & Improve")');
    await extractBtn.click();

    // Wait for AI suggestions panel to appear
    await page.locator('text=AI Suggestions Preview').waitFor({ state: 'visible', timeout: 60000 });
    console.log('   AI suggestions received!');

    // Take a screenshot of AI suggestions
    await page.screenshot({ path: 'tests/e2e/screenshots/ai-suggestions-preview.png', fullPage: true });
    console.log('   📸 Screenshot saved: ai-suggestions-preview.png');

    // ── Click "Apply High & Medium Confidence" ──
    console.log('\n✅ Applying AI suggestions to form...');
    const applyBtn = page.locator('button:has-text("Apply High & Medium Confidence")');
    await applyBtn.click();

    // Wait for AI panel to disappear (suggestions applied)
    await page.locator('text=AI Suggestions Preview').waitFor({ state: 'hidden', timeout: 10000 });
    console.log('   AI suggestions applied to form fields');

    // ── Fill any remaining required fields ──
    console.log('\n📝 Checking and filling any missing required fields...');

    // Deadline might not be set by AI - ensure it's filled
    const deadlineInput = page.locator('input[name="deadline"]');
    const deadlineValue = await deadlineInput.inputValue();
    if (!deadlineValue) {
      const d = new Date();
      d.setDate(d.getDate() + 30);
      await deadlineInput.fill(d.toISOString().split('T')[0]);
      console.log('   Filled deadline: ' + d.toISOString().split('T')[0]);
    }

    // Contact email fallback
    const emailInput = page.locator('input[name="contact_email"]');
    const emailValue = await emailInput.inputValue();
    if (!emailValue) {
      await emailInput.fill('hiring@freshworks.com');
      console.log('   Filled contact email fallback');
    }

    // Contact name fallback
    const nameInput = page.locator('input[name="contact_name"]');
    const nameValue = await nameInput.inputValue();
    if (!nameValue) {
      await nameInput.fill('Priya Sundaram');
      console.log('   Filled contact name fallback');
    }

    // ── Publish ──
    console.log('\n🚀 Publishing job...');
    const publishBtn = page.locator('button:has-text("Publish Job")');
    await publishBtn.waitFor({ state: 'visible', timeout: 5000 });
    await publishBtn.click();

    // Wait for redirect
    await page.waitForURL((url) => !url.pathname.includes('/post'), { timeout: 30000, waitUntil: 'commit' });
    await page.waitForTimeout(1500);
    console.log('   Job published successfully!');

    // ── Verify ──
    console.log('\n🔍 Verifying job appears on the grid...');
    await page.goto(`${BASE_URL}/jobs`);
    await page.locator('text=Find Your Next Opportunity').first().waitFor({ state: 'visible', timeout: 15000 });

    // Try to find by company name (AI-extracted)
    const freshworksLocator = page.locator('text=Freshworks').first();
    await freshworksLocator.waitFor({ state: 'visible', timeout: 10000 });

    console.log('\n🎉 AI-powered job posting complete and verified!');
    console.log('   View it at: http://localhost:3001/jobs?view=grid');

  } catch (err) {
    console.error('\n💥 Fatal error:', err.message);
    await page.screenshot({ path: 'tests/e2e/screenshots/ai-job-fatal.png', fullPage: true });
    console.log('   📸 Error screenshot saved: ai-job-fatal.png');
  } finally {
    console.log('\n⏹️  Keeping browser open for 30s so you can inspect. Close manually when done.');
    await page.waitForTimeout(30000);
    await browser.close();
  }
})();
