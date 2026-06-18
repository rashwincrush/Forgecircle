import { renderHook, waitFor } from '@testing-library/react';
import useProfileContact from '../useProfileContact';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(),
  },
}));

describe('useProfileContact', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('returns locked when no userId provided', () => {
    const { result } = renderHook(() => useProfileContact(null));
    expect(result.current.isLocked).toBe(true);
    expect(result.current.email).toBeNull();
    expect(result.current.phone_number).toBeNull();
    expect(result.current.loading).toBe(false);
  });

  test('fetches contact details via RPC', async () => {
    supabase.rpc.mockResolvedValue({
      data: [{ email: 'alice@example.com', phone_number: '+1234567890', has_private_email: false, has_private_phone: false }],
      error: null,
    });

    const { result } = renderHook(() => useProfileContact('user-123'));

    await waitFor(() => expect(result.current.loading).toBe(false));

    expect(result.current.email).toBe('alice@example.com');
    expect(result.current.phone_number).toBe('+1234567890');
    expect(result.current.isLocked).toBe(false);
    expect(result.current.has_private_email).toBe(false);
    expect(result.current.has_private_phone).toBe(false);
    expect(result.current.error).toBeNull();

    expect(supabase.rpc).toHaveBeenCalledWith('get_profile_contact_details', { target_user_id: 'user-123' });
  });

  test('returns locked when RPC returns null fields', async () => {
    supabase.rpc.mockResolvedValue({
      data: [{ email: null, phone_number: null, has_private_email: true, has_private_phone: true }],
      error: null,
    });

    const { result } = renderHook(() => useProfileContact('user-456'));

    await waitFor(() => expect(result.current.loading).toBe(false));

    expect(result.current.isLocked).toBe(true);
    expect(result.current.has_private_email).toBe(true);
  });

  test('handles RPC error gracefully', async () => {
    supabase.rpc.mockRejectedValue(new Error('RPC failed'));

    const { result } = renderHook(() => useProfileContact('user-789'));

    await waitFor(() => expect(result.current.loading).toBe(false), { timeout: 5000 });

    expect(result.current.error).toBeTruthy();
    expect(result.current.isLocked).toBe(true);
  });
});
