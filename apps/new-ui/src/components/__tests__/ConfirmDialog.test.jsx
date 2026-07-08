import { render, screen, fireEvent } from '@testing-library/react';
import ConfirmDialog from '@/components/ConfirmDialog';

describe('ConfirmDialog', () => {
  test('renders nothing when open is false', () => {
    const { container } = render(<ConfirmDialog open={false} message="Test" />);
    expect(container.firstChild).toBeNull();
  });

  test('renders dialog when open is true', () => {
    render(
      <ConfirmDialog open={true} title="Confirm Action" message="Are you sure?" />
    );
    expect(screen.getByText('Confirm Action')).toBeInTheDocument();
    expect(screen.getByText('Are you sure?')).toBeInTheDocument();
  });

  test('uses default title when not provided', () => {
    render(<ConfirmDialog open={true} message="Test" />);
    const titles = screen.getAllByText('Confirm');
    expect(titles.length).toBeGreaterThan(0);
  });

  test('shows custom confirm label', () => {
    render(<ConfirmDialog open={true} message="Test" confirmLabel="Delete" />);
    expect(screen.getByText('Delete')).toBeInTheDocument();
  });

  test('shows custom cancel label', () => {
    render(<ConfirmDialog open={true} message="Test" cancelLabel="Dismiss" />);
    expect(screen.getByText('Dismiss')).toBeInTheDocument();
  });

  test('calls onConfirm when confirm button clicked', () => {
    const onConfirm = jest.fn();
    render(
      <ConfirmDialog
        open={true}
        title="My Title"
        message="Test"
        onConfirm={onConfirm}
      />
    );
    fireEvent.click(screen.getByRole('button', { name: 'Confirm' }));
    expect(onConfirm).toHaveBeenCalledTimes(1);
  });

  test('calls onCancel when cancel button clicked', () => {
    const onCancel = jest.fn();
    render(
      <ConfirmDialog
        open={true}
        title="My Title"
        message="Test"
        onCancel={onCancel}
      />
    );
    fireEvent.click(screen.getByRole('button', { name: 'Cancel' }));
    expect(onCancel).toHaveBeenCalledTimes(1);
  });

  test('calls onCancel when backdrop clicked', () => {
    const onCancel = jest.fn();
    const { container } = render(
      <ConfirmDialog open={true} message="Test" onCancel={onCancel} />
    );
    const backdrop = container.querySelector('[aria-hidden="true"]');
    fireEvent.click(backdrop);
    expect(onCancel).toHaveBeenCalledTimes(1);
  });

  test('does not call onCancel on backdrop click when loading', () => {
    const onCancel = jest.fn();
    const { container } = render(
      <ConfirmDialog open={true} message="Test" onCancel={onCancel} loading={true} />
    );
    const backdrop = container.querySelector('[aria-hidden="true"]');
    fireEvent.click(backdrop);
    expect(onCancel).not.toHaveBeenCalled();
  });

  test('shows loading text when loading', () => {
    render(<ConfirmDialog open={true} message="Test" loading={true} />);
    expect(screen.getByText('Sending...')).toBeInTheDocument();
  });

  test('disables buttons when loading', () => {
    render(<ConfirmDialog open={true} message="Test" loading={true} />);
    expect(screen.getByText('Sending...')).toBeDisabled();
    expect(screen.getByText('Cancel')).toBeDisabled();
  });

  test('has role=dialog', () => {
    render(<ConfirmDialog open={true} message="Test" />);
    expect(screen.getByRole('dialog')).toBeInTheDocument();
  });

  test('has aria-modal=true', () => {
    render(<ConfirmDialog open={true} message="Test" />);
    expect(screen.getByRole('dialog')).toHaveAttribute('aria-modal', 'true');
  });

  test('has aria-labelledby pointing to title', () => {
    render(<ConfirmDialog open={true} title="My Title" message="Test" />);
    const dialog = screen.getByRole('dialog');
    const labelledBy = dialog.getAttribute('aria-labelledby');
    expect(document.getElementById(labelledBy)).toHaveTextContent('My Title');
  });

  test('has aria-describedby pointing to message', () => {
    render(<ConfirmDialog open={true} message="My message" />);
    const dialog = screen.getByRole('dialog');
    const describedBy = dialog.getAttribute('aria-describedby');
    expect(document.getElementById(describedBy)).toHaveTextContent('My message');
  });

  test('closes on Escape key when not loading', () => {
    const onCancel = jest.fn();
    render(<ConfirmDialog open={true} message="Test" onCancel={onCancel} />);
    fireEvent.keyDown(document, { key: 'Escape' });
    expect(onCancel).toHaveBeenCalledTimes(1);
  });

  test('does not close on Escape key when loading', () => {
    const onCancel = jest.fn();
    render(
      <ConfirmDialog open={true} message="Test" onCancel={onCancel} loading={true} />
    );
    fireEvent.keyDown(document, { key: 'Escape' });
    expect(onCancel).not.toHaveBeenCalled();
  });
});
