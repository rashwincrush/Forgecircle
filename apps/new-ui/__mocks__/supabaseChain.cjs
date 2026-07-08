// Helper to create a thenable Supabase mock chain
// Usage: const { chain, supabase } = createSupabaseMock();
// Then: chain.__setValue({ data: [...], err: null });
function createSupabaseMock() {
  const chain = {
    __value: { data: null, count: 0, err: null },
    select: jest.fn().mockReturnThis(),
    order: jest.fn().mockReturnThis(),
    range: jest.fn().mockReturnThis(),
    eq: jest.fn().mockReturnThis(),
    ilike: jest.fn().mockReturnThis(),
    or: jest.fn().mockReturnThis(),
    limit: jest.fn().mockReturnThis(),
    in: jest.fn().mockReturnThis(),
    gte: jest.fn().mockReturnThis(),
    lt: jest.fn().mockReturnThis(),
    delete: jest.fn().mockReturnThis(),
    insert: jest.fn().mockReturnThis(),
    upsert: jest.fn().mockReturnThis(),
    update: jest.fn().mockReturnThis(),
    maybeSingle: jest.fn().mockReturnThis(),
    single: jest.fn().mockReturnThis(),
    count: jest.fn().mockReturnThis(),
    then: jest.fn(function (resolve) {
      resolve(chain.__value);
    }),
  };

  const supabase = {
    from: jest.fn(() => chain),
    auth: {
      resetPasswordForEmail: jest.fn(),
    },
  };

  return { chain, supabase };
}

module.exports = { createSupabaseMock };
