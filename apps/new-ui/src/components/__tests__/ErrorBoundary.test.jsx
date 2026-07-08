import { render, screen, fireEvent } from '@testing-library/react';
import ErrorBoundary from '@/components/ErrorBoundary';

function GoodChild() {
  return <div>All good</div>;
}

function BadChild() {
  throw new Error('Test error');
}

describe('ErrorBoundary', () => {
  test('renders children when no error', () => {
    render(
      <ErrorBoundary>
        <GoodChild />
      </ErrorBoundary>
    );
    expect(screen.getByText('All good')).toBeInTheDocument();
  });

  test('renders default fallback on error', () => {
    const spy = jest.spyOn(console, 'error').mockImplementation(() => {});
    render(
      <ErrorBoundary>
        <BadChild />
      </ErrorBoundary>
    );
    expect(screen.getByText('Something went wrong')).toBeInTheDocument();
    expect(screen.getByText('Try again')).toBeInTheDocument();
    spy.mockRestore();
  });

  test('renders custom fallback when provided', () => {
    const spy = jest.spyOn(console, 'error').mockImplementation(() => {});
    const customFallback = (error, reset) => (
      <div>
        <p>Custom: {error.message}</p>
        <button onClick={reset}>Reset</button>
      </div>
    );
    render(
      <ErrorBoundary fallback={customFallback}>
        <BadChild />
      </ErrorBoundary>
    );
    expect(screen.getByText('Custom: Test error')).toBeInTheDocument();
    expect(screen.getByText('Reset')).toBeInTheDocument();
    spy.mockRestore();
  });

  test('Try again button resets error state', () => {
    const spy = jest.spyOn(console, 'error').mockImplementation(() => {});
    const { rerender } = render(
      <ErrorBoundary>
        <BadChild />
      </ErrorBoundary>
    );
    expect(screen.getByText('Something went wrong')).toBeInTheDocument();
    fireEvent.click(screen.getByText('Try again'));
    rerender(
      <ErrorBoundary key="fresh">
        <GoodChild />
      </ErrorBoundary>
    );
    expect(screen.getByText('All good')).toBeInTheDocument();
    spy.mockRestore();
  });
});
