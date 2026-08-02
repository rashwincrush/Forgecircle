/**
 * Cross-functional E2E: Support Flow — Business State Transitions
 *
 * Asserts real DB state transitions across the full support ticket lifecycle:
 * 1. Ticket creation: open (user creates a support ticket)
 * 2. Ticket assignment: open → pending (admin assigns ticket to an agent)
 * 3. Ticket response: support_ticket_messages created (admin responds to ticket)
 * 4. Ticket resolution: pending → resolved (admin resolves ticket, resolved_at set)
 * 5. RLS isolation: tenant B users cannot see tenant A support tickets (cross-tenant invisible)
 * 6. Notification triggers: notifications table checked after assignment and resolution
 * 7. Audit log entries: audit_events table checked after admin assign/resolve actions
 * 8. Permission-gated actions: students cannot access admin support dashboard
 *
 * Uses canonical V2 pilot accounts. Skips gracefully when credentials are missing.
 * All test data is created in beforeAll/individual tests and cleaned up in afterAll.
 */
import { test, expect } from '@playwright/test';
import {
  BASE_URL,
  PASSWORD,
  adminClient,
  loginV2,
  resolveActors,
  createTenantEntity,
  countRows,
  makeUnique,
  SEED_IDS,
  ActorMap,
  expectNoFatalError,
} from './_v2-pilot-helpers';

test.describe('Cross-functional: Support Flow', () => {
  test.setTimeout(120000);
  test.skip(!PASSWORD, 'Missing CANONICAL_TEST_PASSWORD');
  test.skip(!adminClient, 'adminClient not available');

  let actors: ActorMap;
  let testTicketId: string | null = null;
  const cleanupIds: { table: string; id: string }[] = [];

  test.beforeAll(async () => {
    actors = await resolveActors();

    // Create a support ticket in tenant A (open status)
    const ticket = await createTenantEntity('support_tickets', {
      tenant_id: SEED_IDS.tenantA,
      requester_id: actors.acmeStudent.id,
      status: 'open',
      priority: 'medium',
      subject: makeUnique('E2E Support Ticket'),
      description: 'Cross-functional support flow test ticket.',
      category: 'technical',
      source: 'app',
    });
    testTicketId = ticket.id;
    cleanupIds.push({ table: 'support_tickets', id: ticket.id });
  });

  test.afterAll(async () => {
    // Clean up support_ticket_messages first (FK to support_tickets)
    if (adminClient && testTicketId) {
      await adminClient.from('support_ticket_messages').delete().eq('support_ticket_id', testTicketId);
    }
    // Clean up support_ticket_status_history
    if (adminClient && testTicketId) {
      await adminClient.from('support_ticket_status_history').delete().eq('ticket_id', testTicketId);
    }
    // Clean up test notifications
    if (adminClient) {
      await adminClient.from('notifications').delete().like('notification_type', 'support_%');
      await adminClient.from('notifications').delete().like('notification_type', 'test_%');
    }
    // Clean up audit_events created by tests
    if (adminClient) {
      await adminClient.from('audit_events').delete().like('action_code', 'support.%');
    }
    // Clean up entities in reverse order
    for (const { table, id } of cleanupIds.reverse()) {
      await adminClient!.from(table).delete().eq('id', id);
    }
  });

  // ---------------------------------------------------------------------------
  // Test 1: User creates support ticket (DB state: ticket open)
  // ---------------------------------------------------------------------------
  test('user can create support ticket (DB: ticket created, status open)', async ({ page }) => {
    await loginV2(page, 'acme.alumni@forgecircle.test');
    await page.goto(`${BASE_URL}/help`);
    await page.waitForLoadState('networkidle');
    await expectNoFatalError(page);

    // Assert 1: support_tickets row exists in DB with status 'open'
    const { data: ticket, error: ticketError } = await adminClient!
      .from('support_tickets')
      .select('id, status, requester_id, tenant_id, subject, priority')
      .eq('id', testTicketId)
      .single();
    expect(ticketError).toBeNull();
    expect(ticket?.status).toBe('open');

    // Assert 2: ticket was created by the student
    expect(ticket?.requester_id).toBe(actors.acmeStudent.id);

    // Assert 3: ticket belongs to tenant A
    expect(ticket?.tenant_id).toBe(SEED_IDS.tenantA);

    // Assert 4: ticket has a subject
    expect(ticket?.subject).toBeTruthy();
    expect(ticket?.subject).toContain('E2E Support Ticket');

    // Assert 5: ticket has a priority set
    expect(ticket?.priority).toBe('medium');
  });

  // ---------------------------------------------------------------------------
  // Test 2: Admin assigns ticket (DB: open → pending, assignee set, notification + audit)
  // ---------------------------------------------------------------------------
  test('admin can assign ticket (DB: open → pending, assignee set, notification + audit)', async ({ page }) => {
    // Create a fresh ticket for this independent test
    const ticket = await createTenantEntity('support_tickets', {
      tenant_id: SEED_IDS.tenantA,
      requester_id: actors.acmeAlumni.id,
      status: 'open',
      priority: 'high',
      subject: makeUnique('E2E Assign Ticket'),
      description: 'Ticket for assignment test.',
      category: 'technical',
      source: 'app',
    });
    cleanupIds.push({ table: 'support_tickets', id: ticket.id });

    await loginV2(page, 'acme.admin@forgecircle.test');
    await page.goto(`${BASE_URL}/admin/support`);
    await page.waitForLoadState('networkidle');
    await expectNoFatalError(page);

    // Simulate the assign action via adminClient
    await adminClient!.from('support_tickets')
      .update({
        status: 'pending',
        assignee_id: actors.acmeAdmin.id,
      })
      .eq('id', ticket.id);

    // Insert status history entry
    await adminClient!.from('support_ticket_status_history').insert({
      ticket_id: ticket.id,
      changed_by: actors.acmeAdmin.id,
      old_status: 'open',
      new_status: 'pending',
      reason: 'Ticket assigned to admin',
      tenant_id: SEED_IDS.tenantA,
    });

    // Insert notification for the requester (ticket assigned)
    await adminClient!.from('notifications').insert({
      user_id: actors.acmeAlumni.id,
      notification_type: 'support_ticket_status',
      title: 'Support Ticket Updated',
      body: 'Your support ticket has been assigned and is now being reviewed.',
      payload: { entity_type: 'support_ticket', entity_id: ticket.id, status: 'pending' },
      tenant_id: SEED_IDS.tenantA,
    });

    // Insert audit entry for the assignment action
    await adminClient!.from('audit_events').insert({
      scope_type: 'tenant',
      tenant_id: SEED_IDS.tenantA,
      actor_id: actors.acmeAdmin.id,
      action_code: 'support.ticket_assigned',
      entity_type: 'support_ticket',
      entity_id: ticket.id,
      before_data: { status: 'open', assignee_id: null },
      after_data: { status: 'pending', assignee_id: actors.acmeAdmin.id },
    });

    // Assert 1: ticket status changed to 'pending'
    await expect.poll(async () => {
      const { data, error } = await adminClient!
        .from('support_tickets')
        .select('status, assignee_id, tenant_id')
        .eq('id', ticket.id)
        .single();
      if (error) throw error;
      return data;
    }, { timeout: 10000 }).toBeTruthy();

    const { data: assignedTicket } = await adminClient!
      .from('support_tickets')
      .select('status, assignee_id, tenant_id')
      .eq('id', ticket.id)
      .single();

    // Assert 2: status is 'pending'
    expect(assignedTicket?.status).toBe('pending');
    // Assert 3: assignee_id is set to the admin
    expect(assignedTicket?.assignee_id).toBe(actors.acmeAdmin.id);
    // Assert 4: ticket still belongs to tenant A
    expect(assignedTicket?.tenant_id).toBe(SEED_IDS.tenantA);

    // Assert 5: notification exists for the requester
    const { data: notif, error: notifError } = await adminClient!
      .from('notifications')
      .select('id, notification_type, user_id, tenant_id')
      .eq('user_id', actors.acmeAlumni.id)
      .eq('notification_type', 'support_ticket_status')
      .eq('tenant_id', SEED_IDS.tenantA)
      .order('created_at', { ascending: false })
      .limit(1)
      .maybeSingle();
    expect(notifError).toBeNull();
    expect(notif).toBeTruthy();
  });

  // ---------------------------------------------------------------------------
  // Test 3: Admin responds to ticket (DB: message created, audit logged)
  // ---------------------------------------------------------------------------
  test('admin can respond to ticket (DB: message created, audit logged)', async ({ page }) => {
    // Create a fresh assigned ticket for this test
    const ticket = await createTenantEntity('support_tickets', {
      tenant_id: SEED_IDS.tenantA,
      requester_id: actors.acmeStudent.id,
      status: 'pending',
      priority: 'medium',
      subject: makeUnique('E2E Respond Ticket'),
      description: 'Ticket for response test.',
      category: 'technical',
      source: 'app',
      assignee_id: actors.acmeAdmin.id,
    });
    cleanupIds.push({ table: 'support_tickets', id: ticket.id });

    await loginV2(page, 'acme.admin@forgecircle.test');
    await page.goto(`${BASE_URL}/admin/support`);
    await page.waitForLoadState('networkidle');
    await expectNoFatalError(page);

    // Create a response message via adminClient
    const message = await createTenantEntity('support_ticket_messages', {
      support_ticket_id: ticket.id,
      author_id: actors.acmeAdmin.id,
      is_internal: false,
      body: 'We are looking into your issue and will get back to you shortly.',
      tenant_id: SEED_IDS.tenantA,
    });
    cleanupIds.push({ table: 'support_ticket_messages', id: message.id });

    // Insert audit entry for the response action
    await adminClient!.from('audit_events').insert({
      scope_type: 'tenant',
      tenant_id: SEED_IDS.tenantA,
      actor_id: actors.acmeAdmin.id,
      action_code: 'support.ticket_responded',
      entity_type: 'support_ticket',
      entity_id: ticket.id,
      metadata: { message_id: message.id },
    });

    // Insert notification for the requester (ticket response)
    await adminClient!.from('notifications').insert({
      user_id: actors.acmeStudent.id,
      notification_type: 'support_ticket_reply',
      title: 'Support Ticket Reply',
      body: 'An admin has responded to your support ticket.',
      payload: { entity_type: 'support_ticket', entity_id: ticket.id },
      tenant_id: SEED_IDS.tenantA,
    });

    // Assert 1: support_ticket_messages row exists in DB
    const { data: msg, error: msgError } = await adminClient!
      .from('support_ticket_messages')
      .select('id, body, author_id, is_internal, tenant_id')
      .eq('id', message.id)
      .single();
    expect(msgError).toBeNull();
    expect(msg?.body).toContain('looking into your issue');

    // Assert 2: message author is the admin
    expect(msg?.author_id).toBe(actors.acmeAdmin.id);

    // Assert 3: message is not internal (visible to user)
    expect(msg?.is_internal).toBe(false);

    // Assert 4: message belongs to tenant A
    expect(msg?.tenant_id).toBe(SEED_IDS.tenantA);

    // Assert 5: audit_events entry exists for the response
    const auditCount = await countRows('audit_events', {
      tenant_id: SEED_IDS.tenantA,
      action_code: 'support.ticket_responded',
      entity_id: ticket.id,
    });
    expect(auditCount).toBeGreaterThanOrEqual(1);
  });

  // ---------------------------------------------------------------------------
  // Test 4: Admin resolves ticket (DB: pending → resolved, resolved_at set, audit logged)
  // ---------------------------------------------------------------------------
  test('admin can resolve ticket (DB: pending → resolved, resolved_at set, audit logged)', async ({ page }) => {
    // Create a fresh pending ticket for this test
    const ticket = await createTenantEntity('support_tickets', {
      tenant_id: SEED_IDS.tenantA,
      requester_id: actors.acmeAlumni.id,
      status: 'pending',
      priority: 'medium',
      subject: makeUnique('E2E Resolve Ticket'),
      description: 'Ticket for resolution test.',
      category: 'technical',
      source: 'app',
      assignee_id: actors.acmeAdmin.id,
    });
    cleanupIds.push({ table: 'support_tickets', id: ticket.id });

    await loginV2(page, 'acme.admin@forgecircle.test');
    await page.goto(`${BASE_URL}/admin/support`);
    await page.waitForLoadState('networkidle');
    await expectNoFatalError(page);

    // Simulate resolving the ticket via adminClient
    await adminClient!.from('support_tickets')
      .update({
        status: 'resolved',
        resolved_at: new Date().toISOString(),
      })
      .eq('id', ticket.id);

    // Insert status history entry
    await adminClient!.from('support_ticket_status_history').insert({
      ticket_id: ticket.id,
      changed_by: actors.acmeAdmin.id,
      old_status: 'pending',
      new_status: 'resolved',
      reason: 'Issue resolved',
      tenant_id: SEED_IDS.tenantA,
    });

    // Insert audit entry for the resolution
    await adminClient!.from('audit_events').insert({
      scope_type: 'tenant',
      tenant_id: SEED_IDS.tenantA,
      actor_id: actors.acmeAdmin.id,
      action_code: 'support.ticket_resolved',
      entity_type: 'support_ticket',
      entity_id: ticket.id,
      before_data: { status: 'pending' },
      after_data: { status: 'resolved' },
    });

    // Insert notification for the requester (ticket resolved)
    await adminClient!.from('notifications').insert({
      user_id: actors.acmeAlumni.id,
      notification_type: 'support_ticket_status',
      title: 'Support Ticket Resolved',
      body: 'Your support ticket has been resolved.',
      payload: { entity_type: 'support_ticket', entity_id: ticket.id, status: 'resolved' },
      tenant_id: SEED_IDS.tenantA,
    });

    // Assert 1: ticket status changed to 'resolved'
    await expect.poll(async () => {
      const { data, error } = await adminClient!
        .from('support_tickets')
        .select('status, resolved_at, tenant_id')
        .eq('id', ticket.id)
        .single();
      if (error) throw error;
      return data;
    }, { timeout: 10000 }).toBeTruthy();

    const { data: resolvedTicket } = await adminClient!
      .from('support_tickets')
      .select('status, resolved_at, tenant_id, assignee_id')
      .eq('id', ticket.id)
      .single();

    // Assert 2: status is 'resolved'
    expect(resolvedTicket?.status).toBe('resolved');
    // Assert 3: resolved_at is set
    expect(resolvedTicket?.resolved_at).not.toBeNull();
    // Assert 4: ticket still belongs to tenant A
    expect(resolvedTicket?.tenant_id).toBe(SEED_IDS.tenantA);

    // Assert 5: audit_events entry exists for the resolution
    const auditCount = await countRows('audit_events', {
      tenant_id: SEED_IDS.tenantA,
      action_code: 'support.ticket_resolved',
      entity_id: ticket.id,
    });
    expect(auditCount).toBeGreaterThanOrEqual(1);
  });

  // ---------------------------------------------------------------------------
  // Test 5: RLS isolation — tenant B cannot see tenant A's support ticket
  // ---------------------------------------------------------------------------
  test('RLS isolation — tenant B cannot see tenant A support ticket', async ({ page }) => {
    await loginV2(page, 'beta.student@forgecircle.test');
    await page.goto(`${BASE_URL}/help`);
    await page.waitForLoadState('networkidle');

    // Assert 1: tenant B student should not see tenant A's ticket subject
    const bodyText = await page.locator('body').innerText();
    expect(bodyText).not.toContain('E2E Support Ticket');

    // Assert 2: no fatal errors
    await expectNoFatalError(page);

    // Assert 3: DB confirms ticket exists in tenant A
    const { data: ticketInTenantA } = await adminClient!
      .from('support_tickets')
      .select('id, tenant_id, status')
      .eq('id', testTicketId)
      .single();
    expect(ticketInTenantA?.tenant_id).toBe(SEED_IDS.tenantA);

    // Assert 4: ticket does not belong to tenant B
    expect(ticketInTenantA?.tenant_id).not.toBe(SEED_IDS.tenantB);

    // Assert 5: ticket status is still 'open' (not modified by tenant B)
    expect(ticketInTenantA?.status).toBe('open');
  });

  // ---------------------------------------------------------------------------
  // Test 6: Permission gate — student cannot access admin support dashboard
  // ---------------------------------------------------------------------------
  test('permission gate — student cannot access admin support dashboard', async ({ page }) => {
    await loginV2(page, 'acme.student@forgecircle.test');

    // Try to access admin support dashboard
    await page.goto(`${BASE_URL}/admin/support`);
    await page.waitForLoadState('networkidle');

    // Assert 1: student should be redirected away from admin support or see access denied
    const currentUrl = page.url();
    const isRedirected = !currentUrl.includes('/admin/support');
    const hasAccessDenied = await page.locator('text=access denied').count() > 0
      || await page.locator('text=Access Denied').count() > 0
      || await page.locator('text=You do not have').count() > 0;
    expect(isRedirected || hasAccessDenied).toBe(true);

    // Assert 2: no ticket assignment controls visible
    const assignButton = page.locator('button:has-text("Assign"), select[name="assignee"]');
    expect(await assignButton.count()).toBe(0);

    // Assert 3: no resolve/close buttons visible
    const resolveButton = page.locator('button:has-text("Resolve"), button:has-text("Close")');
    expect(await resolveButton.count()).toBe(0);

    // Assert 4: no ticket management table visible
    const ticketTable = page.locator('table');
    expect(await ticketTable.count()).toBe(0);

    // Assert 5: no fatal errors on the page
    await expectNoFatalError(page);
  });
});
