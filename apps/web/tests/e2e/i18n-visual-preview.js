/**
 * Visual i18n Preview Generator
 *
 * Reads all locale JSON files and generates a self-contained HTML page
 * that renders the ForgeCircle UI with translations for each language.
 * Playwright then screenshots each language state.
 *
 * Output: test-results/i18n-visual-{locale}.png
 */
const { chromium } = require('@playwright/test');
const fs = require('fs');
const path = require('path');

const LOCALES_DIR = path.join(__dirname, '..', '..', 'src', 'i18n', 'locales');
const OUTPUT_DIR = path.join(__dirname, '..', 'test-results', 'i18n-visual');
const BASE_URL = process.env.PRODUCTION_E2E_BASE_URL || 'http://localhost:3000';

const LOCALE_META = {
  en: { name: 'English', nativeName: 'English', flag: '🇬🇧', rtl: false },
  hi: { name: 'Hindi', nativeName: 'हिन्दी', flag: '🇮🇳', rtl: false },
  ar: { name: 'Arabic', nativeName: 'العربية', flag: '🇦🇪', rtl: true },
  ta: { name: 'Tamil', nativeName: 'தமிழ்', flag: '🇮🇳', rtl: false },
  bn: { name: 'Bengali', nativeName: 'বাংলা', flag: '🇧🇩', rtl: false },
};

const LOCALES = Object.keys(LOCALE_META);

function loadTranslations() {
  const translations = {};
  for (const loc of LOCALES) {
    const filePath = path.join(LOCALES_DIR, `${loc}.json`);
    translations[loc] = JSON.parse(fs.readFileSync(filePath, 'utf8'));
  }
  return translations;
}

function generatePreviewHTML(translations, activeLocale) {
  const meta = LOCALE_METADATA[activeLocale];
  const t = translations[activeLocale];
  const dir = meta.rtl ? 'rtl' : 'ltr';

  // Helper to get nested translation
  function tr(key) {
    const parts = key.split('.');
    let val = t;
    for (const p of parts) {
      val = val?.[p];
    }
    return typeof val === 'string' ? val : key;
  }

  // Build language buttons
  const langButtons = LOCALES.map((loc) => {
    const m = LOCALE_META[loc];
    const isActive = loc === activeLocale;
    return `<button class="lang-btn ${isActive ? 'active' : ''}" onclick="switchLang('${loc}')">
      <span class="flag">${m.flag}</span>
      <span class="name">${m.nativeName}</span>
      ${isActive ? '<span class="check">✓</span>' : ''}
    </button>`;
  }).join('');

  // Build nav items
  const navItems = ['dashboard', 'directory', 'jobs', 'events', 'groups', 'mentorship', 'messages', 'profile']
    .map((key) => `<a class="nav-item">${tr(`nav.${key}`)}</a>`)
    .join('');

  // Build dashboard stats
  const stats = [
    { label: tr('dashboard.connections'), value: '1,247' },
    { label: tr('dashboard.jobs'), value: '38' },
    { label: tr('dashboard.events'), value: '12' },
    { label: tr('dashboard.groups'), value: '7' },
  ].map(s => `<div class="stat-card">
    <div class="stat-value">${s.value}</div>
    <div class="stat-label">${s.label}</div>
  </div>`).join('');

  // Build job cards
  const jobs = [
    { title: 'Senior Software Engineer', company: 'TechCorp', location: 'Bangalore', type: tr('jobs.fullTime'), salary: '₹15-25 LPA' },
    { title: 'Product Manager', company: 'InnovateLabs', location: 'Mumbai', type: tr('jobs.fullTime'), salary: '₹20-30 LPA' },
    { title: 'Data Analyst', company: 'DataDrive', location: 'Remote', type: tr('jobs.remote'), salary: '₹8-12 LPA' },
  ].map(j => `<div class="job-card">
    <div class="job-title">${j.title}</div>
    <div class="job-company">${j.company} • ${j.location}</div>
    <div class="job-meta"><span class="badge">${j.type}</span> <span class="salary">${j.salary}</span></div>
    <button class="apply-btn">${tr('jobs.apply')}</button>
  </div>`).join('');

  // Build post job form preview
  const postJobFields = [
    { label: tr('postJob.jobTitle'), placeholder: 'Senior Software Engineer' },
    { label: tr('postJob.company'), placeholder: 'TechCorp India' },
    { label: tr('postJob.location'), placeholder: 'Bangalore, Karnataka' },
    { label: tr('postJob.salaryMin'), placeholder: '₹15,00,000' },
  ].map(f => `<div class="form-field">
    <label>${f.label}</label>
    <input type="text" placeholder="${f.placeholder}" value="${f.placeholder}" />
  </div>`).join('');

  // Build settings section
  const settingsItems = [
    tr('settings.profile'), tr('settings.account'), tr('settings.notifications'),
    tr('settings.privacy'), tr('settings.security'), tr('settings.language'),
  ].map(s => `<div class="settings-item">${s}</div>`).join('');

  // Build events
  const events = [
    { title: 'Alumni Meetup 2026', date: '15 Aug 2026', rsvp: tr('events.rsvp') },
    { title: 'Tech Talk: AI in Education', date: '22 Aug 2026', rsvp: tr('events.rsvp') },
  ].map(e => `<div class="event-card">
    <div class="event-date">${e.date}</div>
    <div class="event-title">${e.title}</div>
    <button class="rsvp-btn">${e.rsvp}</button>
  </div>`).join('');

  // Build messages preview
  const messages = [
    { name: 'Priya Sharma', preview: tr('messages.send') + '...', time: '2:30 PM' },
    { name: 'Raj Kumar', preview: tr('messages.typeMessage'), time: '1:15 PM' },
    { name: 'Anita Desai', preview: tr('messages.send') + '...', time: 'Yesterday' },
  ].map(m => `<div class="msg-item">
    <div class="msg-avatar">👤</div>
    <div class="msg-content">
      <div class="msg-name">${m.name}</div>
      <div class="msg-preview">${m.preview}</div>
    </div>
    <div class="msg-time">${m.time}</div>
  </div>`).join('');

  // All translations embedded for JS switching
  const allTranslations = JSON.stringify(translations);

  return `<!DOCTYPE html>
<html lang="${activeLocale}" dir="${dir}">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>ForgeCircle — ${meta.nativeName} (${activeLocale})</title>
<style>
  * { margin: 0; padding: 0; box-sizing: border-box; }
  body {
    font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', 'Noto Sans', sans-serif;
    background: #f8fafc; color: #1e293b; padding: 0;
  }
  .app { display: flex; min-height: 100vh; }

  /* Sidebar */
  .sidebar {
    width: 240px; background: #111b2e; color: #cbd5e1;
    padding: 20px 0; flex-shrink: 0;
  }
  .sidebar-brand {
    padding: 0 20px 20px; font-size: 20px; font-weight: 700; color: #fff;
    border-bottom: 1px solid rgba(255,255,255,0.1); margin-bottom: 12px;
  }
  .nav-item {
    display: block; padding: 12px 20px; color: #94a3b8;
    text-decoration: none; font-size: 14px; cursor: pointer;
    transition: all 0.2s;
  }
  .nav-item:hover { background: rgba(255,255,255,0.05); color: #fff; }
  .nav-item.active { background: rgba(59,130,246,0.2); color: #60a5fa; border-right: 3px solid #3b82f6; }

  /* Main content */
  .main { flex: 1; padding: 24px; overflow-x: hidden; }
  .header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 24px; }
  .header h1 { font-size: 24px; font-weight: 700; }
  .header-welcome { font-size: 14px; color: #64748b; margin-top: 4px; }

  /* Language toggle */
  .lang-section {
    background: #fff; border-radius: 12px; padding: 20px;
    margin-bottom: 24px; box-shadow: 0 1px 3px rgba(0,0,0,0.08);
  }
  .lang-section h3 { font-size: 16px; font-weight: 600; margin-bottom: 8px; display: flex; align-items: center; gap: 8px; }
  .lang-section .desc { font-size: 13px; color: #64748b; margin-bottom: 16px; }
  .lang-buttons { display: flex; flex-wrap: wrap; gap: 8px; }
  .lang-btn {
    display: flex; align-items: center; gap: 8px;
    padding: 10px 16px; border: 2px solid #e2e8f0; border-radius: 8px;
    background: #fff; cursor: pointer; font-size: 14px; transition: all 0.2s;
  }
  .lang-btn:hover { border-color: #93c5fd; background: #eff6ff; }
  .lang-btn.active { border-color: #3b82f6; background: #eff6ff; color: #1d4ed8; font-weight: 600; }
  .lang-btn .flag { font-size: 18px; }
  .lang-btn .check { color: #3b82f6; font-weight: 700; }

  /* Stats */
  .stats-grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 16px; margin-bottom: 24px; }
  .stat-card { background: #fff; border-radius: 12px; padding: 20px; box-shadow: 0 1px 3px rgba(0,0,0,0.08); }
  .stat-value { font-size: 28px; font-weight: 700; color: #1e293b; }
  .stat-label { font-size: 13px; color: #64748b; margin-top: 4px; }

  /* Section title */
  .section-title { font-size: 18px; font-weight: 600; margin: 24px 0 16px; }

  /* Two column layout */
  .two-col { display: grid; grid-template-columns: 1fr 1fr; gap: 20px; }

  /* Job cards */
  .job-card { background: #fff; border-radius: 12px; padding: 18px; margin-bottom: 12px; box-shadow: 0 1px 3px rgba(0,0,0,0.08); }
  .job-title { font-size: 16px; font-weight: 600; }
  .job-company { font-size: 13px; color: #64748b; margin: 4px 0 8px; }
  .job-meta { display: flex; gap: 12px; align-items: center; margin-bottom: 12px; }
  .badge { background: #dbeafe; color: #1d4ed8; padding: 4px 10px; border-radius: 6px; font-size: 12px; font-weight: 500; }
  .salary { font-size: 13px; color: #059669; font-weight: 600; }
  .apply-btn { background: #3b82f6; color: #fff; border: none; padding: 8px 20px; border-radius: 8px; font-size: 14px; cursor: pointer; font-weight: 500; }

  /* Form fields */
  .form-card { background: #fff; border-radius: 12px; padding: 20px; box-shadow: 0 1px 3px rgba(0,0,0,0.08); }
  .form-field { margin-bottom: 16px; }
  .form-field label { display: block; font-size: 13px; font-weight: 500; margin-bottom: 6px; color: #374151; }
  .form-field input { width: 100%; padding: 10px 12px; border: 1px solid #d1d5db; border-radius: 8px; font-size: 14px; }

  /* Settings */
  .settings-card { background: #fff; border-radius: 12px; padding: 8px; box-shadow: 0 1px 3px rgba(0,0,0,0.08); }
  .settings-item { padding: 14px 16px; border-bottom: 1px solid #f1f5f9; font-size: 14px; cursor: pointer; }
  .settings-item:last-child { border-bottom: none; }
  .settings-item:hover { background: #f8fafc; }

  /* Events */
  .event-card { background: #fff; border-radius: 12px; padding: 16px; margin-bottom: 10px; box-shadow: 0 1px 3px rgba(0,0,0,0.08); display: flex; align-items: center; gap: 16px; }
  .event-date { background: #fef3c7; color: #92400e; padding: 8px 12px; border-radius: 8px; font-size: 13px; font-weight: 600; white-space: nowrap; }
  .event-title { flex: 1; font-size: 15px; font-weight: 500; }
  .rsvp-btn { background: #ecfdf5; color: #065f46; border: 1px solid #a7f3d0; padding: 6px 16px; border-radius: 8px; font-size: 13px; cursor: pointer; }

  /* Messages */
  .msg-card { background: #fff; border-radius: 12px; overflow: hidden; box-shadow: 0 1px 3px rgba(0,0,0,0.08); }
  .msg-item { display: flex; align-items: center; gap: 12px; padding: 14px 16px; border-bottom: 1px solid #f1f5f9; }
  .msg-item:last-child { border-bottom: none; }
  .msg-avatar { width: 40px; height: 40px; background: #e0e7ff; border-radius: 50%; display: flex; align-items: center; justify-content: center; font-size: 18px; }
  .msg-content { flex: 1; }
  .msg-name { font-size: 14px; font-weight: 600; }
  .msg-preview { font-size: 13px; color: #94a3b8; margin-top: 2px; }
  .msg-time { font-size: 12px; color: #cbd5e1; }

  /* Toast */
  .toast {
    position: fixed; bottom: 24px; right: 24px;
    background: #059669; color: #fff; padding: 12px 20px;
    border-radius: 8px; font-size: 14px; box-shadow: 0 4px 12px rgba(0,0,0,0.15);
    z-index: 1000; animation: slideUp 0.3s ease;
  }
  [dir="rtl"] .toast { right: auto; left: 24px; }
  @keyframes slideUp { from { transform: translateY(20px); opacity: 0; } to { transform: translateY(0); opacity: 1; } }

  /* RTL adjustments */
  [dir="rtl"] .sidebar { border-right: none; border-left: 1px solid rgba(255,255,255,0.1); }
  [dir="rtl"] .nav-item.active { border-right: none; border-left: 3px solid #3b82f6; }
  [dir="rtl"] .text-right { text-align: left; }

  /* Info banner */
  .info-banner {
    background: linear-gradient(135deg, #3b82f6, #8b5cf6); color: #fff;
    border-radius: 12px; padding: 16px 20px; margin-bottom: 24px;
    display: flex; align-items: center; gap: 12px; font-size: 14px;
  }
  .info-banner .icon { font-size: 24px; }
</style>
</head>
<body>
<div class="app">
  <!-- Sidebar -->
  <div class="sidebar">
    <div class="sidebar-brand">🔗 ForgeCircle</div>
    ${navItems}
  </div>

  <!-- Main content -->
  <div class="main">
    <div class="header">
      <div>
        <h1>${tr('dashboard.welcome')}, Ashwin!</h1>
        <div class="header-welcome">${tr('dashboard.subtitle')}</div>
      </div>
    </div>

    <!-- Info banner showing current language -->
    <div class="info-banner">
      <span class="icon">${meta.flag}</span>
      <span><strong>${meta.name} (${activeLocale})</strong> — ${meta.nativeName} • Direction: ${dir.toUpperCase()}</span>
    </div>

    <!-- Language Toggle Section -->
    <div class="lang-section">
      <h3>🌐 ${tr('settings.language')}</h3>
      <div class="desc">${tr('language.description') || 'Choose your preferred language'}</div>
      <div class="lang-buttons">${langButtons}</div>
    </div>

    <!-- Stats -->
    <div class="stats-grid">${stats}</div>

    <!-- Two columns: Jobs + Events -->
    <div class="section-title">${tr('nav.jobs')}</div>
    <div class="two-col">
      <div>${jobs}</div>
      <div>
        <div class="section-title" style="font-size:16px">${tr('nav.events')}</div>
        ${events}
      </div>
    </div>

    <!-- Post Job Form Preview -->
    <div class="section-title">${tr('postJob.title') || tr('nav.postJob') || 'Post a Job'}</div>
    <div class="form-card">
      ${postJobFields}
      <button class="apply-btn" style="margin-top:8px;width:100%">${tr('common.save')}</button>
    </div>

    <!-- Settings + Messages -->
    <div class="two-col" style="margin-top:24px">
      <div>
        <div class="section-title" style="font-size:16px">${tr('nav.profile')}</div>
        <div class="settings-card">${settingsItems}</div>
      </div>
      <div>
        <div class="section-title" style="font-size:16px">${tr('nav.messages')}</div>
        <div class="msg-card">${messages}</div>
      </div>
    </div>
  </div>
</div>

<script>
  const ALL_TRANSLATIONS = ${allTranslations};
  const LOCALE_META = ${JSON.stringify(LOCALE_META)};

  function getNested(obj, key) {
    return key.split('.').reduce((o, k) => o?.[k], obj);
  }

  function switchLang(locale) {
    // Re-render the page with new translations
    // We'll just reload with a hash parameter
    window.location.hash = locale;
    window.location.reload();
  }

  // Show toast on load
  const toast = document.createElement('div');
  toast.className = 'toast';
  toast.textContent = '${meta.flag} ${meta.nativeName}';
  document.body.appendChild(toast);
  setTimeout(() => toast.remove(), 3000);
</script>
</body>
</html>`;
}

// Need to define LOCALE_METADATA inside the function scope
const LOCALE_METADATA = LOCALE_META;

async function run() {
  // Load translations
  const translations = loadTranslations();
  console.log('Loaded translations for:', Object.keys(translations).join(', '));

  // Create output directory
  if (!fs.existsSync(OUTPUT_DIR)) {
    fs.mkdirSync(OUTPUT_DIR, { recursive: true });
  }

  // Launch browser
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext({
    viewport: { width: 1400, height: 900 },
    deviceScaleFactor: 2, // Retina quality
  });

  for (const locale of LOCALES) {
    const html = generatePreviewHTML(translations, locale);
    const htmlPath = path.join(OUTPUT_DIR, `preview-${locale}.html`);
    fs.writeFileSync(htmlPath, html);

    const page = await context.newPage();
    await page.goto(`file://${htmlPath}`);
    await page.waitForTimeout(1000); // Wait for fonts to render

    const screenshotPath = path.join(OUTPUT_DIR, `i18n-visual-${locale}.png`);
    await page.screenshot({ path: screenshotPath, fullPage: true });
    console.log(`✅ Screenshot saved: ${screenshotPath}`);

    await page.close();
  }

  // Also generate a comparison grid (all 5 side by side)
  const gridPage = await context.newPage();
  const gridHTML = `
  <!DOCTYPE html>
  <html><head><style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body { background: #1e293b; padding: 20px; font-family: sans-serif; }
    h1 { color: #fff; text-align: center; margin-bottom: 20px; font-size: 24px; }
    .grid { display: grid; grid-template-columns: 1fr; gap: 20px; }
    .item { background: #fff; border-radius: 8px; overflow: hidden; }
    .item-header { padding: 12px 20px; background: #3b82f6; color: #fff; font-size: 16px; font-weight: 600; display: flex; align-items: center; gap: 8px; }
    .item img { width: 100%; display: block; }
  </style></head><body>
    <h1>ForgeCircle i18n Visual Comparison — 5 Languages</h1>
    <div class="grid">
      ${LOCALES.map(loc => {
        const m = LOCALE_META[loc];
        return `<div class="item">
          <div class="item-header">${m.flag} ${m.name} (${loc}) — ${m.nativeName} — ${m.rtl ? 'RTL' : 'LTR'}</div>
          <img src="i18n-visual-${loc}.png" />
        </div>`;
      }).join('')}
    </div>
  </body></html>`;
  fs.writeFileSync(path.join(OUTPUT_DIR, 'comparison-grid.html'), gridHTML);
  await gridPage.goto(`file://${path.join(OUTPUT_DIR, 'comparison-grid.html')}`);
  await gridPage.waitForTimeout(2000);
  await gridPage.screenshot({ path: path.join(OUTPUT_DIR, 'i18n-comparison-all.png'), fullPage: true });
  console.log('✅ Comparison grid saved');
  await gridPage.close();

  await browser.close();
  console.log('\n=== All visual screenshots generated ===');
  console.log(`Output directory: ${OUTPUT_DIR}`);
  console.log('Files:');
  for (const loc of LOCALES) {
    console.log(`  - i18n-visual-${loc}.png`);
  }
  console.log('  - i18n-comparison-all.png (all 5 side by side)');
}

run().catch(console.error);
