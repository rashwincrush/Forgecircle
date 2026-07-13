// Support Mock Data — dev-only mock tickets for rich demo experience
// Used by useSupportAdmin.js when running on localhost for demo/QA purposes.

/**
 * Generate mock support tickets for local development.
 */
export function getMockSupportTickets() {
  return [
    {
      id: 'mock-001',
      ticket_type: 'bug',
      subject: 'Cannot upload profile picture',
      description: 'Profile photo upload fails with a 500 error on mobile.',
      status: 'open',
      priority: 'high',
      created_at: new Date(Date.now() - 86400000).toISOString(),
      user_email: 'testuser@example.com',
      user_name: 'Test User',
    },
    {
      id: 'mock-002',
      ticket_type: 'feature_request',
      subject: 'Add dark mode support',
      description: 'Would love to see a dark mode option in settings.',
      status: 'in_progress',
      priority: 'medium',
      created_at: new Date(Date.now() - 172800000).toISOString(),
      user_email: 'alumni@example.com',
      user_name: 'Alumni User',
    },
    {
      id: 'mock-003',
      ticket_type: 'question',
      subject: 'How do I reset my password?',
      description: 'I forgot my password and the reset email is not arriving.',
      status: 'resolved',
      priority: 'low',
      created_at: new Date(Date.now() - 259200000).toISOString(),
      user_email: 'student@example.com',
      user_name: 'Student User',
    },
  ];
}

/**
 * Generate a mock support ticket detail for local development.
 */
export function getMockSupportTicketDetail(id) {
  const tickets = getMockSupportTickets();
  const ticket = tickets.find((t) => t.id === id) || tickets[0];
  return {
    ...ticket,
    messages: [
      {
        id: 'msg-001',
        author: ticket.user_name,
        author_email: ticket.user_email,
        body: ticket.description,
        created_at: ticket.created_at,
        is_admin: false,
      },
      {
        id: 'msg-002',
        author: 'Support Team',
        author_email: 'support@forgecircle.in',
        body: 'Thank you for reaching out. We are looking into this and will get back to you shortly.',
        created_at: new Date(Date.now() - 43200000).toISOString(),
        is_admin: true,
      },
    ],
  };
}
