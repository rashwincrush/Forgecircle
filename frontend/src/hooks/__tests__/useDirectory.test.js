import { renderHook, waitFor } from '@testing-library/react';
import useDirectory from '../useDirectory';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    from: jest.fn(() => ({
      select: jest.fn().mockReturnThis(),
      insert: jest.fn().mockReturnThis(),
      eq: jest.fn().mockReturnThis(),
      order: jest.fn().mockReturnThis(),
      range: jest.fn().mockReturnThis(),
      maybeSingle: jest.fn().mockResolvedValue({ data: null, error: null }),
    })),
    rpc: jest.fn(),
  },
}));

describe('useDirectory', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('loads from public view when source=public', async () => {
    const mockFrom = jest.fn().mockReturnValue({
      select: jest.fn().mockReturnValue({
        data: [
          { id: '1', full_name: 'Alice', location_city: 'Chennai', location_country: 'India' },
        ],
        error: null,
      }),
    });
    supabase.from = mockFrom;

    const { result } = renderHook(() => useDirectory({ source: 'public' }));

    await waitFor(() => expect(result.current.loading).toBe(false));

    expect(mockFrom).toHaveBeenCalledWith('alumni_directory_public');
    expect(result.current.items).toHaveLength(1);
    expect(result.current.items[0].full_name).toBe('Alice');
    expect(result.current.items[0].location).toBe('Chennai, India');
  });

  test('loads from base directory RPC when no search query', async () => {
    supabase.rpc.mockResolvedValue({ data: [{ id: '2', full_name: 'Bob' }], error: null });

    const { result } = renderHook(() => useDirectory({ source: 'rpc' }));

    await waitFor(() => expect(result.current.loading).toBe(false));

    expect(supabase.rpc).toHaveBeenCalledWith('get_directory_profiles');
    expect(result.current.items).toHaveLength(1);
  });

  test('applies client-side filtering on loaded data', async () => {
    supabase.rpc.mockResolvedValue({
      data: [
        { id: '3', full_name: 'Charlie', graduation_year: 2015, department: 'CS', degree_program: 'B.Tech' },
        { id: '4', full_name: 'Dana', graduation_year: 2018, department: 'EE', degree_program: 'B.E.' },
      ],
      error: null,
    });

    const { result } = renderHook(() =>
      useDirectory({ source: 'rpc', query: 'char', filters: { department: 'CS' }, sort: 'name_asc', page: 1, pageSize: 24 })
    );

    await waitFor(() => expect(result.current.loading).toBe(false));

    expect(result.current.items).toHaveLength(1);
    expect(result.current.items[0].full_name).toBe('Charlie');
  });

  test('handles RPC error and returns empty', async () => {
    supabase.rpc.mockRejectedValue(new Error('fail'));

    const { result } = renderHook(() => useDirectory({ source: 'rpc' }));

    await waitFor(() => expect(result.current.loading).toBe(false), { timeout: 5000 });

    expect(result.current.error).toBeTruthy();
    expect(result.current.items).toHaveLength(0);
  });
});
