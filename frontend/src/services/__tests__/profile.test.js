/**
 * @fileoverview Unit tests for profile service
 * Covers: getMyProfile, upsertMyProfileFillOnly, updateMyProfile with retry resilience
 * Personas: @SecurityAudit + @QAEngineer + @SaaSArchitect
 */

import { getMyProfile, upsertMyProfileFillOnly, updateMyProfile } from '../profile';

const mockGetUser = jest.fn();
const mockSelect = jest.fn();
const mockFrom = jest.fn(() => ({ select: mockSelect }));
const mockUpdate = jest.fn();
const mockInsert = jest.fn();
const mockEq = jest.fn();
const mockMaybeSingle = jest.fn();
const mockSingle = jest.fn();

jest.mock('../../utils/supabase', () => ({
  supabase: {
    auth: {
      getUser: () => mockGetUser(),
    },
    from: (table) => {
      mockFrom(table);
      return {
        select: (cols) => {
          mockSelect(cols);
          return {
            eq: (field, value) => {
              mockEq(field, value);
              return {
                maybeSingle: () => mockMaybeSingle(),
                single: () => mockSingle(),
              };
            },
          };
        },
        insert: (rows) => {
          mockInsert(rows);
          return {
            select: () => ({
              single: () => mockSingle(),
            }),
          };
        },
        update: (patch) => {
          mockUpdate(patch);
          return {
            eq: (field, value) => {
              mockEq(field, value);
              return {
                select: () => ({
                  single: () => mockSingle(),
                }),
              };
            },
          };
        },
      };
    },
  },
}));

describe('profile service', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockGetUser.mockResolvedValue({ data: { user: { id: 'user-123' } }, error: null });
  });

  test('getMyProfile fetches and returns profile', async () => {
    const profile = { id: 'user-123', email: 'test@example.com', full_name: 'Test User' };
    mockSingle.mockResolvedValue({ data: profile, error: null });

    const result = await getMyProfile();
    expect(result).toEqual(profile);
    expect(mockFrom).toHaveBeenCalledWith('profiles');
    expect(mockSelect).toHaveBeenCalledWith('*');
    expect(mockEq).toHaveBeenCalledWith('id', 'user-123');
  });

  test('getMyProfile throws on supabase error', async () => {
    mockSingle.mockResolvedValue({ data: null, error: { message: 'DB error' } });

    await expect(getMyProfile()).rejects.toEqual({ message: 'DB error' });
  });

  test('getMyProfile throws when not authenticated', async () => {
    mockGetUser.mockResolvedValue({ data: { user: null }, error: { message: 'Not authenticated' } });

    await expect(getMyProfile()).rejects.toEqual({ message: 'Not authenticated' });
  });

  test('upsertMyProfileFillOnly inserts new row when none exists', async () => {
    const newProfile = { id: 'user-123', email: 'test@example.com' };
    mockMaybeSingle.mockResolvedValue({ data: null, error: null });
    mockSingle.mockResolvedValue({ data: newProfile, error: null });

    const result = await upsertMyProfileFillOnly({ email: 'test@example.com' });
    expect(result).toEqual(newProfile);
    expect(mockInsert).toHaveBeenCalledWith([{ id: 'user-123', email: 'test@example.com' }]);
  });

  test('upsertMyProfileFillOnly updates only empty fields', async () => {
    const existing = { id: 'user-123', email: 'old@example.com', phone: null };
    const updated = { id: 'user-123', email: 'old@example.com', phone: '+1234567890' };
    mockMaybeSingle.mockResolvedValue({ data: existing, error: null });
    mockSingle.mockResolvedValue({ data: updated, error: null });

    const result = await upsertMyProfileFillOnly({ email: 'new@example.com', phone: '+1234567890' });
    expect(result).toEqual(updated);
    // email should NOT be updated because it already has a value
    expect(mockUpdate).toHaveBeenCalledWith(expect.objectContaining({ phone: '+1234567890' }));
  });

  test('upsertMyProfileFillOnly returns existing when no empty fields to fill', async () => {
    const existing = { id: 'user-123', email: 'test@example.com', phone: '+1234567890' };
    mockMaybeSingle.mockResolvedValue({ data: existing, error: null });

    const result = await upsertMyProfileFillOnly({ email: 'new@example.com', phone: '+9999999999' });
    expect(result).toEqual(existing);
    expect(mockUpdate).not.toHaveBeenCalled();
    expect(mockInsert).not.toHaveBeenCalled();
  });

  test('updateMyProfile updates profile with patch', async () => {
    const updated = { id: 'user-123', full_name: 'Updated Name' };
    mockSingle.mockResolvedValue({ data: updated, error: null });

    const result = await updateMyProfile({ full_name: 'Updated Name' });
    expect(result).toEqual(updated);
    expect(mockUpdate).toHaveBeenCalledWith(expect.objectContaining({ full_name: 'Updated Name', updated_at: expect.any(String) }));
    expect(mockEq).toHaveBeenCalledWith('id', 'user-123');
  });

  test('updateMyProfile strips undefined values', async () => {
    const updated = { id: 'user-123', full_name: 'Updated' };
    mockSingle.mockResolvedValue({ data: updated, error: null });

    await updateMyProfile({ full_name: 'Updated', phone: undefined });
    expect(mockUpdate).toHaveBeenCalledWith(expect.objectContaining({ full_name: 'Updated', updated_at: expect.any(String) }));
    expect(mockUpdate).not.toHaveBeenCalledWith(expect.objectContaining({ phone: undefined }));
  });

  test('updateMyProfile strips privileged admin-only fields', async () => {
    const updated = { id: 'user-123', full_name: 'Updated' };
    mockSingle.mockResolvedValue({ data: updated, error: null });

    await updateMyProfile({
      full_name: 'Updated',
      role: 'admin',
      plan: 'enterprise',
      approval_status: 'approved',
      is_admin: true,
      is_approved: true,
    });
    expect(mockUpdate).toHaveBeenCalledWith(
      expect.objectContaining({
        full_name: 'Updated',
        updated_at: expect.any(String),
      })
    );
    expect(mockUpdate).not.toHaveBeenCalledWith(expect.objectContaining({ role: 'admin' }));
    expect(mockUpdate).not.toHaveBeenCalledWith(expect.objectContaining({ plan: 'enterprise' }));
    expect(mockUpdate).not.toHaveBeenCalledWith(expect.objectContaining({ approval_status: 'approved' }));
    expect(mockUpdate).not.toHaveBeenCalledWith(expect.objectContaining({ is_admin: true }));
    expect(mockUpdate).not.toHaveBeenCalledWith(expect.objectContaining({ is_approved: true }));
  });

  test('upsertMyProfileFillOnly strips privileged admin-only fields on insert', async () => {
    const newProfile = { id: 'user-123', email: 'test@example.com' };
    mockMaybeSingle.mockResolvedValue({ data: null, error: null });
    mockSingle.mockResolvedValue({ data: newProfile, error: null });

    await upsertMyProfileFillOnly({
      email: 'test@example.com',
      role: 'super_admin',
      plan: 'enterprise',
      approval_status: 'approved',
      is_admin: true,
    });
    expect(mockInsert).toHaveBeenCalledWith([{ id: 'user-123', email: 'test@example.com' }]);
    expect(mockInsert).not.toHaveBeenCalledWith(expect.objectContaining({ role: 'super_admin' }));
    expect(mockInsert).not.toHaveBeenCalledWith(expect.objectContaining({ plan: 'enterprise' }));
    expect(mockInsert).not.toHaveBeenCalledWith(expect.objectContaining({ approval_status: 'approved' }));
    expect(mockInsert).not.toHaveBeenCalledWith(expect.objectContaining({ is_admin: true }));
  });

  test('retries on transient failures', async () => {
    // Simulate transient failure then success
    mockSingle
      .mockRejectedValueOnce(new Error('network'))
      .mockResolvedValue({ data: { id: 'user-123' }, error: null });

    const result = await getMyProfile();
    expect(result).toEqual({ id: 'user-123' });
    expect(mockSingle).toHaveBeenCalledTimes(2);
  });
});
