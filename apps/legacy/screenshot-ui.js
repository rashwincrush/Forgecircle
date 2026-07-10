const { chromium } = require('playwright');

(async () => {
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext({
    viewport: { width: 1440, height: 900 },
    deviceScaleFactor: 2,
    bypassCSP: true,
  });

  // Intercept supabase API calls
  await context.route('**/*.supabase.co/**', async (route) => {
    const url = route.request().url();
    const method = route.request().method();
    
    if (url.includes('/auth/v1/session') || url.includes('/auth/v1/token')) {
      return route.fulfill({
        status: 200, contentType: 'application/json',
        body: JSON.stringify({
          access_token: 'mock-token', refresh_token: 'mock-refresh',
          token_type: 'bearer', expires_in: 3600,
          user: { id: '123', email: 'test@example.com', aud: 'authenticated', role: 'authenticated' },
        }),
      });
    }
    if (url.includes('/rest/v1/profiles') && method === 'GET') {
      return route.fulfill({
        status: 200, contentType: 'application/json',
        body: JSON.stringify([{
          id: '123', first_name: 'Ashwin', last_name: 'Test',
          email: 'test@example.com', role: 'alumni',
          graduation_year: 2020, degree: 'BSc Computer Science',
          company: 'ForgeCircle', position: 'Founder',
          location: 'San Francisco, CA',
          bio: 'Building the future of alumni networks.',
          linkedin_url: 'https://linkedin.com/in/test',
          github_url: 'https://github.com/test', avatar_url: null,
        }]),
      });
    }
    if (url.includes('/rest/v1/alumni')) {
      const names = [['Sarah','Chen'],['Michael','Patel'],['Emily','Rodriguez'],['David','Kim'],['Jessica','Thompson'],['Daniel','Lee'],['Rachel','Martinez'],['James','Anderson']];
      return route.fulfill({
        status: 200, contentType: 'application/json',
        body: JSON.stringify(names.map(([fn,ln],i) => ({
          id: String(i+1), first_name: fn, last_name: ln,
          email: `alumni${i+1}@example.com`, role: 'alumni',
          graduation_year: 2018+(i%5),
          degree: ['BSc CS','BA Econ','BEng ME','MSc DS','BSc Psych'][i%5],
          company: ['Google','Meta','Apple','Amazon','Microsoft','Netflix','Spotify','Airbnb'][i],
          position: ['SWE','PM','Designer','DS','EM'][i%5],
          location: ['SF, CA','NY, NY','Seattle, WA','Austin, TX','Boston, MA'][i%5],
          avatar_url: null,
        }))),
      });
    }
    if (url.includes('/rest/v1/events')) {
      const events = ['Annual Alumni Reunion 2026','Tech Networking Night','Career Fair Spring','Founder Meetup','AI/ML Workshop'];
      return route.fulfill({
        status: 200, contentType: 'application/json',
        body: JSON.stringify(events.map((title,i) => ({
          id: String(i+1), title,
          description: 'Join us for an exciting evening of networking and reconnecting with fellow alumni. Share stories, build connections, and grow your professional network.',
          event_date: `2026-0${i+1}-15T18:00:00Z`,
          location: ['San Francisco, CA','New York, NY','Online','Seattle, WA','Boston, MA'][i],
          capacity: 100, organizer_id: '123', image_url: null,
        }))),
      });
    }
    if (url.includes('/rest/v1/jobs')) {
      const jobs = [['Senior Software Engineer','Google'],['Product Manager','Meta'],['UX Designer','Apple'],['Data Scientist','Amazon'],['DevOps Engineer','Microsoft'],['Frontend Developer','Netflix']];
      return route.fulfill({
        status: 200, contentType: 'application/json',
        body: JSON.stringify(jobs.map(([title,company],i) => ({
          id: String(i+1), title, company,
          location: ['San Francisco, CA','New York, NY','Seattle, WA','Austin, TX','Boston, MA','Remote'][i],
          job_type: 'Full-time', salary_range: '$120k-$180k',
          description: 'We are looking for an experienced professional to join our growing team. Great benefits and stock options available.',
          posted_by: '123', created_at: '2026-07-01T00:00:00Z',
        }))),
      });
    }
    if (url.includes('/rest/v1/mentor')) {
      const mentors = [['Robert','Williams'],['Lisa','Garcia'],['Kevin','OConnor'],['Maria','Silva'],['Thomas','Baker'],['Jennifer','Walsh']];
      return route.fulfill({
        status: 200, contentType: 'application/json',
        body: JSON.stringify(mentors.map(([fn,ln],i) => ({
          id: String(i+1), first_name: fn, last_name: ln,
          email: `mentor${i+1}@example.com`, role: 'alumni',
          expertise: ['Engineering Leadership','Product Strategy','Startup Fundraising','Career Transitions','AI/ML','Design Systems'][i],
          bio: 'Experienced mentor passionate about helping alumni grow their careers and navigate challenges.',
          graduation_year: 2010+i, avatar_url: null,
        }))),
      });
    }
    if (url.includes('/rest/v1/rsvp') || url.includes('/rest/v1/job_applications') || url.includes('/rest/v1/saved_jobs') || url.includes('/rest/v1/mentorship_requests') || url.includes('/rest/v1/notifications')) {
      return route.fulfill({ status: 200, contentType: 'application/json', body: '[]' });
    }
    return route.continue();
  });

  // Inject mock Supabase session into localStorage before page loads
  const mockSession = JSON.stringify({
    access_token: 'mock-token',
    refresh_token: 'mock-refresh',
    token_type: 'bearer',
    expires_in: 3600,
    expires_at: Math.floor(Date.now()/1000) + 3600,
    user: { id: '123', email: 'test@example.com', aud: 'authenticated', role: 'authenticated', app_metadata: {}, user_metadata: {} },
  });

  const allPages = [
    { name: '01-landing', url: 'http://localhost:3001/', auth: false },
    { name: '02-login', url: 'http://localhost:3001/login', auth: false },
    { name: '03-dashboard', url: 'http://localhost:3001/dashboard', auth: true },
    { name: '04-directory', url: 'http://localhost:3001/directory', auth: true },
    { name: '05-events', url: 'http://localhost:3001/events', auth: true },
    { name: '06-jobs', url: 'http://localhost:3001/jobs', auth: true },
    { name: '07-mentorship', url: 'http://localhost:3001/mentorship', auth: true },
    { name: '08-profile', url: 'http://localhost:3001/profile', auth: true },
    { name: '09-settings', url: 'http://localhost:3001/settings', auth: true },
  ];

  for (const p of allPages) {
    const page = await context.newPage();
    
    if (p.auth) {
      // Inject localStorage before page loads
      await page.addInitScript((session) => {
        // Supabase stores auth in localStorage with project ref key
        const keys = ['sb-sjksibkuxvduuuvakwqx-auth-token', 'sb-123-auth-token'];
        for (const key of keys) {
          localStorage.setItem(key, session);
        }
      }, mockSession);
    }

    try {
      await page.goto(p.url, { waitUntil: 'networkidle', timeout: 15000 });
      await page.waitForTimeout(3000);
      await page.screenshot({ path: `/tmp/new-ui-screenshots/${p.name}.png`, fullPage: false });
      const bodyText = await page.evaluate(() => document.body.innerText.substring(0, 120));
      console.log(`OK: ${p.name} | "${bodyText.substring(0, 80)}"`);
    } catch (e) {
      console.log(`ERR: ${p.name} | ${e.message.substring(0, 80)}`);
    }
    await page.close();
  }

  // Mobile views
  const mobileCtx = await browser.newContext({
    viewport: { width: 390, height: 844 },
    deviceScaleFactor: 3,
    bypassCSP: true,
  });
  
  // Copy routes to mobile context
  await mobileCtx.route('**/*.supabase.co/**', async (route) => {
    const url = route.request().url();
    if (url.includes('/auth/')) {
      return route.fulfill({ status: 200, contentType: 'application/json',
        body: JSON.stringify({ access_token: 'mock', refresh_token: 'mock', user: { id: '123', email: 't@t.com' } }) });
    }
    if (url.includes('/rest/v1/')) {
      return route.fulfill({ status: 200, contentType: 'application/json', body: '[]' });
    }
    return route.continue();
  });

  const mobilePages = [
    { name: '10-mobile-landing', url: 'http://localhost:3001/', auth: false },
    { name: '11-mobile-dashboard', url: 'http://localhost:3001/dashboard', auth: true },
  ];

  for (const p of mobilePages) {
    const mp = await mobileCtx.newPage();
    if (p.auth) {
      await mp.addInitScript((session) => {
        localStorage.setItem('sb-sjksibkuxvduuuvakwqx-auth-token', session);
      }, mockSession);
    }
    try {
      await mp.goto(p.url, { waitUntil: 'networkidle', timeout: 15000 });
      await mp.waitForTimeout(2000);
      await mp.screenshot({ path: `/tmp/new-ui-screenshots/${p.name}.png` });
      console.log(`OK: ${p.name}`);
    } catch (e) {
      console.log(`ERR: ${p.name} | ${e.message.substring(0, 80)}`);
    }
    await mp.close();
  }

  await browser.close();
  console.log('Done!');
})();
