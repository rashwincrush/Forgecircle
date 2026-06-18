import { renderHook, waitFor } from '@testing-library/react';
import useDirectorySecure from '../useDirectorySecure';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(),
  },
}));

describe('useDirectorySecure', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('returns loading=true initially', () => {
    supabase.rpc.mockReturnValue(new Promise(() => {})); // never resolves
    const { result } = renderHook(() => useDirectorySecure({}));
    expect(result.current.loading).toBe(true);
    expect(result.current.data).toEqual([]);
    expect(result.current.error).toBeNull();
  });

  test('fetches profiles via 5-arg RPC and returns data', async () => {
    supabase.rpc.mockResolvedValue({
      data: [
        { id: 'a', full_name: 'Alice', total_count: 1 },
      ],
      error: null,
    });

    const { result } = renderHook(() => useDirectorySecure({ search: 'ali', page: 1, pageSize: 24, sortBy: 'full_name,asc' }));

    await waitFor(() => expect(result.current.loading).toBe(false));

    expect(result.current.data).toHaveLength(1);
    expect(result.current.data[0].full_name).toBe('Alice');
    expect(result.current.totalCount).toBe(1);
    expect(result.current.error).toBeNull();

    expect(supabase.rpc).toHaveBeenCalledWith('get_directory_profiles_secure', expect.objectContaining({
      p_search: 'ali',
      p_limit: 24,
      p_offset: 0,
      p_sort_field: 'name',
      p_sort_dir: 'asc',
    }));
  });

  test('falls back to 3-arg RPC when 5-arg fails', async () => {
    supabase.rpc
      .mockRejectedValueOnce(new Error('5-arg not found'))
      .mockResolvedValueOnce({
        data: [{ id: 'b', full_name: 'Bob' }],
        error: null,
      });

    const { result } = renderHook(() => useDirectorySecure({ search: 'bob', page: 1, pageSize: 24, sortBy: 'full_name,asc' }));

    await waitFor(() => expect(result.current.loading).toBe(false));

    expect(result.current.data).toHaveLength(1);
    expect(supabase.rpc).toHaveBeenCalledTimes(2);
  });

  test('handles RPC error gracefully', async () => {
    supabase.rpc.mockRejectedValue(new Error('DB down'));

    const { result } = renderHook(() => useDirectorySecure({}));

    await waitFor(() => expect(result.current.loading).toBe(false), { timeout: 5000 });

    expect(result.current.error).toBeTruthy();
    expect(result.current.data).toEqual([]);
    expect(result.current.totalCount).toBe(0);
  });

  test('does not update state after unmount', async () => {
    supabase.rpc.mockResolvedValue({ data: [{ id: 'c', full_name: 'Carol' }], error: null });

    const { result, unmount } = renderHook(() => useDirectorySecure({}));
    unmount();

    // After unmount, state should not have been updated (no crash)
    expect(result.current.loading).toBe(true);
  });
});
