/**
 * test_batch4_news_notifications_alumnigiving.js
 * Modules: News (14), Notifications (15), Alumni Giving (16)
 */
const {
  login, loginByRole, queryTable, callRPC, insertRow, updateRow, deleteRow,
  TestRunner, PERSONAS, API_KEY, SUPABASE_URL, authHeaders
} = require('./test_harness');

async function main() {
  const runner = new TestRunner('Batch 4: News + Notifications + Alumni Giving');

  console.log('\n--- Module 14: News ---');

  // Test: List news
  await runner.asyncTest('Authenticated user can list news', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'news', { select: 'id,title', limit: 10 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: News comments
  await runner.asyncTest('Can query news_comments', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'news_comments', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Admin can create news
  let createdNewsId = null;
  await runner.asyncTest('Admin can create news', async () => {
    const session = await loginByRole('admin');
    const resp = await insertRow(session.token, 'news', {
      title: 'Test News Article ' + Date.now(),
      slug: 'test-news-article-' + Date.now(),
      content: 'This is a test news article for API testing.',
      author_id: session.user.id,
      status: 'published',
    });
    if (resp.status === 201 && resp.data && resp.data[0]) {
      createdNewsId = resp.data[0].id;
    }
    runner.expect(resp.status === 201 || resp.status === 200, `Create news status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
  });

  // Test: Student cannot create news (RLS)
  await runner.asyncTest('Student CANNOT create news (RLS)', async () => {
    const session = await loginByRole('student');
    const resp = await insertRow(session.token, 'news', {
      title: 'Hack News',
      content: 'Should be blocked',
      author_id: session.user.id,
    });
    runner.expect(resp.status === 401 || resp.status === 403 || (resp.data && resp.data.code),
      `Student should not create news — status=${resp.status}`);
  });

  // Clean up
  if (createdNewsId) {
    const adminSession = await loginByRole('admin');
    await deleteRow(adminSession.token, 'news', { id: createdNewsId });
  }

  console.log('\n--- Module 15: Notifications ---');

  // Test: List notifications
  await runner.asyncTest('User can list own notifications', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'notifications', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Notification preferences
  await runner.asyncTest('User can query notification_preferences', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'notification_preferences', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: notify_user RPC
  await runner.asyncTest('notify_user RPC works', async () => {
    const session = await loginByRole('alumni');
    const otherSession = await loginByRole('student');
    const resp = await callRPC(session.token, 'notify_user', {
      p_recipient_id: otherSession.user.id,
      p_type: 'system',
      p_title: 'Test Notification',
      p_message: 'This is a test notification from API testing',
    });
    runner.expect(resp.status === 200 || resp.status === 204, `notify_user status: ${resp.status}`);
  });

  // Test: mark_notification_read RPC
  await runner.asyncTest('mark_notification_read RPC works', async () => {
    const session = await loginByRole('alumni');
    // Get a notification
    const notifResp = await queryTable(session.token, 'notifications', { select: 'id', limit: 1 });
    if (notifResp.data && notifResp.data.length > 0) {
      const resp = await callRPC(session.token, 'mark_notification_read', {
        p_notification_id: notifResp.data[0].id,
      });
      runner.expect(resp.status === 200 || resp.status === 204, `mark_read status: ${resp.status}`);
    } else {
      runner.block('No notifications to mark read');
    }
  });

  console.log('\n--- Module 16: Alumni Giving ---');

  // Test: List alumni_giving_contributions
  await runner.asyncTest('User can query alumni_giving_contributions', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'alumni_giving_contributions', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Alumni giving items
  await runner.asyncTest('User can query alumni_giving_items', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'alumni_giving_items', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Campaign contributions
  await runner.asyncTest('User can query campaign_contributions', async () => {
    const session = await loginByRole('alumni');
    const resp = await queryTable(session.token, 'campaign_contributions', { select: 'id', limit: 5 });
    runner.expectStatus(resp, 200);
    runner.expectArray(resp);
  });

  // Test: Alumni can create a contribution
  await runner.asyncTest('Alumni can create a contribution', async () => {
    const session = await loginByRole('alumni');
    // First check if there's a giving item to contribute to
    const itemsResp = await queryTable(session.token, 'alumni_giving_items', { select: 'id', limit: 1 });
    if (itemsResp.data && itemsResp.data.length > 0) {
      const resp = await insertRow(session.token, 'alumni_giving_contributions', {
        donor_id: session.user.id,
        item_id: itemsResp.data[0].id,
        amount: 100,
        currency: 'INR',
        status: 'pending',
      });
      runner.expect(resp.status === 201 || resp.status === 200, `Create contribution status: ${resp.status} — ${JSON.stringify(resp.data).substring(0, 200)}`);
      // Clean up
      if (resp.status === 201 && resp.data && resp.data[0]) {
        await deleteRow(session.token, 'alumni_giving_contributions', { id: resp.data[0].id });
      }
    } else {
      runner.block('No giving items available');
    }
  });

  return runner.summary();
}

main().then(summary => {
  console.log('\n=== FINAL RESULT ===');
  console.log(JSON.stringify({ pass: summary.pass, fail: summary.fail, blocked: summary.blocked }));
  process.exit(summary.fail > 0 ? 1 : 0);
}).catch(err => {
  console.error('Fatal error:', err);
  process.exit(1);
});
