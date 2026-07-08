import { render, screen, fireEvent, act } from '@testing-library/react';
import { ToastProvider, useToast } from '@/components/Toast';

function TestConsumer() {
  const toast = useToast();
  return (
    <div>
      <button onClick={() => toast.success('Success message')}>Show Success</button>
      <button onClick={() => toast.error('Error message')}>Show Error</button>
      <button onClick={() => toast.warning('Warning message')}>Show Warning</button>
    </div>
  );
}

function renderWithProvider() {
  return render(
    <ToastProvider>
      <TestConsumer />
    </ToastProvider>
  );
}

describe('Toast', () => {
  test('renders children', () => {
    renderWithProvider();
    expect(screen.getByText('Show Success')).toBeInTheDocument();
  });

  test('shows success toast', () => {
    renderWithProvider();
    fireEvent.click(screen.getByText('Show Success'));
    expect(screen.getByText('Success message')).toBeInTheDocument();
  });

  test('shows error toast', () => {
    renderWithProvider();
    fireEvent.click(screen.getByText('Show Error'));
    expect(screen.getByText('Error message')).toBeInTheDocument();
  });

  test('shows warning toast', () => {
    renderWithProvider();
    fireEvent.click(screen.getByText('Show Warning'));
    expect(screen.getByText('Warning message')).toBeInTheDocument();
  });

  test('toast has role=alert', () => {
    renderWithProvider();
    fireEvent.click(screen.getByText('Show Success'));
    expect(screen.getByRole('alert')).toBeInTheDocument();
  });

  test('toast region has aria-label', () => {
    renderWithProvider();
    fireEvent.click(screen.getByText('Show Success'));
    expect(screen.getByRole('region')).toHaveAttribute('aria-label', 'Notifications');
  });

  test('dismiss button has aria-label', () => {
    renderWithProvider();
    fireEvent.click(screen.getByText('Show Success'));
    expect(screen.getByLabelText('Dismiss notification')).toBeInTheDocument();
  });

  test('dismiss removes toast', () => {
    renderWithProvider();
    fireEvent.click(screen.getByText('Show Success'));
    expect(screen.getByText('Success message')).toBeInTheDocument();
    fireEvent.click(screen.getByLabelText('Dismiss notification'));
    expect(screen.queryByText('Success message')).not.toBeInTheDocument();
  });

  test('auto-dismisses after duration', () => {
    jest.useFakeTimers();
    renderWithProvider();
    fireEvent.click(screen.getByText('Show Success'));
    expect(screen.getByText('Success message')).toBeInTheDocument();
    act(() => {
      jest.advanceTimersByTime(4000);
    });
    expect(screen.queryByText('Success message')).not.toBeInTheDocument();
    jest.useRealTimers();
  });

  test('persists when duration is 0', () => {
    jest.useFakeTimers();
    function PersistentConsumer() {
      const toast = useToast();
      return <button onClick={() => toast.success('Persistent', 0)}>Show</button>;
    }
    render(
      <ToastProvider>
        <PersistentConsumer />
      </ToastProvider>
    );
    fireEvent.click(screen.getByText('Show'));
    act(() => {
      jest.advanceTimersByTime(10000);
    });
    expect(screen.getByText('Persistent')).toBeInTheDocument();
    jest.useRealTimers();
  });

  test('useToast throws when used outside provider', () => {
    function NoProvider() {
      useToast();
      return null;
    }
    expect(() => render(<NoProvider />)).toThrow(
      'useToast must be used within ToastProvider'
    );
  });
});
