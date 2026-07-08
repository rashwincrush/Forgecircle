import { withRetry, withTimeout } from '../withRetry';

describe('withRetry', () => {
  beforeEach(() => {
    jest.useRealTimers();
  });

  test('returns result on first success', async () => {
    const fn = jest.fn().mockResolvedValue('success');
    const result = await withRetry(fn);
    expect(result).toBe('success');
    expect(fn).toHaveBeenCalledTimes(1);
  });

  test('retries on failure then succeeds', async () => {
    const fn = jest.fn()
      .mockRejectedValueOnce(new Error('fail1'))
      .mockResolvedValue('success');
    const result = await withRetry(fn, { maxRetries: 3, delayMs: 10 });
    expect(result).toBe('success');
    expect(fn).toHaveBeenCalledTimes(2);
  });

  test('throws after exhausting retries', async () => {
    const fn = jest.fn().mockRejectedValue(new Error('persistent'));
    await expect(
      withRetry(fn, { maxRetries: 2, delayMs: 10 })
    ).rejects.toThrow('persistent');
    expect(fn).toHaveBeenCalledTimes(2);
  });

  test('calls onRetry callback', async () => {
    const onRetry = jest.fn();
    const fn = jest.fn()
      .mockRejectedValueOnce(new Error('fail'))
      .mockResolvedValue('ok');
    await withRetry(fn, { maxRetries: 2, delayMs: 10, onRetry });
    expect(onRetry).toHaveBeenCalledWith(expect.any(Error), 1);
  });
});

describe('withTimeout', () => {
  test('returns result before timeout', async () => {
    const fn = Promise.resolve('ok');
    const result = await withTimeout(fn, 1000);
    expect(result).toBe('ok');
  });

  test('throws on timeout', async () => {
    const fn = new Promise((resolve) => setTimeout(resolve, 1000, 'ok'));
    await expect(withTimeout(fn, 10)).rejects.toThrow('timed out');
  });

  test('passes through when timeoutMs is 0', async () => {
    const fn = Promise.resolve('ok');
    const result = await withTimeout(fn, 0);
    expect(result).toBe('ok');
  });
});
