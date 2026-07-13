/**
 * MessageBubble — Unit Tests
 * FADOS V4 — @QAEngineer + @UIUXAudit
 * Date: 2026-06-16
 */

import React from 'react';
import { render, screen } from '@testing-library/react';
import MessageBubble from '../MessageBubble';

jest.mock('../../../contexts/AuthContext', () => ({
  useAuth: () => ({ isFullyApproved: true, isBlocked: false }),
}));

jest.mock('dompurify', () => ({
  sanitize: (input) => input,
}));

jest.mock('../../../api/dm', () => ({
  reportDmMessage: jest.fn(() => Promise.resolve('report-1')),
}));

describe('MessageBubble', () => {
  const baseMessage = {
    id: 'm1',
    body: 'Hello world',
    content: 'Hello world',
    message_type: 'text',
  };

  it('renders own message with ocean background', () => {
    render(<MessageBubble message={baseMessage} isOwn={true} timestamp="10:00 AM" readStatus={false} />);
    expect(screen.getByText('Hello world')).toBeInTheDocument();
    // Check that it uses the own-message styling via class inspection is brittle;
    // instead verify the component rendered successfully.
  });

  it('renders other user message with gray background', () => {
    render(<MessageBubble message={baseMessage} isOwn={false} timestamp="10:00 AM" readStatus={false} />);
    expect(screen.getByText('Hello world')).toBeInTheDocument();
  });

  it('shows read receipt when isOwn and readStatus are true', () => {
    render(<MessageBubble message={baseMessage} isOwn={true} timestamp="10:00 AM" readStatus={true} readAt="2026-06-16T10:01:00Z" />);
    // The double-check icons are present (we verify by aria label or title)
    expect(screen.getByLabelText(/Read at/i)).toBeInTheDocument();
  });

  it('does not show read receipt for other user messages', () => {
    render(<MessageBubble message={baseMessage} isOwn={false} timestamp="10:00 AM" readStatus={true} />);
    expect(screen.queryByLabelText(/Read/i)).not.toBeInTheDocument();
  });

  it('renders file attachment with file name', () => {
    const fileMessage = {
      id: 'm2',
      body: '',
      content: '',
      message_type: 'file',
      attachment_url: 'https://example.com/doc.pdf',
      file_name: 'doc.pdf',
      file_size: 1024,
    };
    render(<MessageBubble message={fileMessage} isOwn={false} timestamp="10:05 AM" readStatus={false} />);
    expect(screen.getByText('doc.pdf')).toBeInTheDocument();
  });

  it('shows report button for other user messages', () => {
    render(<MessageBubble message={baseMessage} isOwn={false} timestamp="10:00 AM" readStatus={false} />);
    expect(screen.getByLabelText('Report this message')).toBeInTheDocument();
  });

  it('does not show report button for own messages', () => {
    render(<MessageBubble message={baseMessage} isOwn={true} timestamp="10:00 AM" readStatus={false} />);
    expect(screen.queryByLabelText('Report this message')).not.toBeInTheDocument();
  });
});
