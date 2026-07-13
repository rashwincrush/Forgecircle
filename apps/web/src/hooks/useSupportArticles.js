// Help & Feedback OS — Support Articles / Help Search Hooks
// Batch 1C: Frontend Foundation

import { useQuery, useMutation } from '@tanstack/react-query';
import { searchSupportArticles, recordSupportSearch } from '../api/support';

const ARTICLES_KEY = 'supportArticles';

// ============================================================================
// Query: search articles
// ============================================================================

export function useSupportArticleSearch({ query = '', module = null, limit = 10 } = {}) {
  const trimmed = (query || '').trim();
  return useQuery({
    queryKey: [ARTICLES_KEY, 'search', { query: trimmed, module, limit }],
    queryFn: () => searchSupportArticles({ query: trimmed, module, limit }),
    enabled: trimmed.length > 0,
    staleTime: 1000 * 60 * 5, // 5 minutes
    retry: 1,
  });
}

// ============================================================================
// Mutation: record search
// ============================================================================

export function useRecordSupportSearch() {
  return useMutation({
    mutationFn: recordSupportSearch,
  });
}
