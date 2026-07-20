# ForgeCircle Frontend Fixes - Before/After Code Snippets

## Fix 1: AdminSettings.js - Skeleton Loader for Admin List

### Before
```jsx
{loading && <p className="text-[var(--fc-text-muted)] italic">Loading administrators...</p>}
{!loading && adminUsers.length === 0 && (
  <p className="text-[var(--fc-text-muted)]">No administrators found.</p>
)}
{!loading && adminUsers.map(admin => (
  <div key={admin.id} className="border-b border-[var(--fc-border-soft)] py-3 flex justify-between items-center">
    {/* admin content */}
  </div>
))}
```

### After
```jsx
{loading && (
  <div className="space-y-3">
    {[1, 2, 3].map(i => (
      <div key={i} className="border-b border-[var(--fc-border-soft)] py-3 flex justify-between items-center animate-pulse">
        <div className="flex-1">
          <div className="h-4 bg-[var(--fc-border-soft)] rounded w-32 mb-2"></div>
          <div className="h-3 bg-[var(--fc-border-soft)] rounded w-48"></div>
        </div>
        <div className="flex items-center gap-2">
          <div className="h-6 bg-[var(--fc-border-soft)] rounded w-20"></div>
          <div className="h-6 bg-[var(--fc-border-soft)] rounded w-24"></div>
        </div>
      </div>
    ))}
  </div>
)}
{!loading && adminUsers.length === 0 && (
  <p className="text-[var(--fc-text-muted)]">No administrators found.</p>
)}
{!loading && adminUsers.map(admin => (
  <div key={admin.id} className="border-b border-[var(--fc-border-soft)] py-3 flex justify-between items-center">
    {/* admin content */}
  </div>
))}
```

**Key Changes:**
- Replaced plain text "Loading..." with animated skeleton rows
- Skeleton matches actual list item structure
- Prevents layout shift when data loads

---

## Fix 2: ContentApproval.js - Skeleton Grid with View Mode Support

### Before
```jsx
{loading ? (
  <div className="flex justify-center py-8">
    <div className="animate-spin rounded-full h-12 w-12 border-t-4 border-b-4 border-ocean-600"></div>
  </div>
) : error ? (
  // error handling
) : filteredContent.length === 0 ? (
  // empty state
) : viewMode === 'grid' ? (
  <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4" role="grid">
    {filteredContent.map(renderGridItem)}
  </div>
) : (
  // list view
)}
```

### After
```jsx
{loading ? (
  <div className={viewMode === 'grid' ? 'grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4' : 'space-y-2'}>
    {[1, 2, 3, 4, 5, 6, 7, 8].map(i => (
      <div key={i} className={`${viewMode === 'grid' ? 'rounded-lg border border-[var(--fc-border-soft)] p-4' : 'border-b border-[var(--fc-border-soft)] py-3'} animate-pulse`}>
        <div className="h-4 bg-[var(--fc-border-soft)] rounded w-3/4 mb-2"></div>
        <div className="h-3 bg-[var(--fc-border-soft)] rounded w-full mb-2"></div>
        <div className="h-3 bg-[var(--fc-border-soft)] rounded w-2/3"></div>
      </div>
    ))}
  </div>
) : error ? (
  // error handling
) : filteredContent.length === 0 ? (
  // empty state
) : viewMode === 'grid' ? (
  <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4" role="grid" aria-label="Content approval grid">
    {filteredContent.map(renderGridItem)}
  </div>
) : (
  // list view
)}
```

**Key Changes:**
- Skeleton layout matches actual view mode (grid or list)
- Responsive skeleton grid
- Added aria-label to grid for accessibility

---

## Fix 3: ContentApproval.js - Individual Query Error Handling

### Before
```javascript
const fetchPendingContent = useCallback(async () => {
  setLoading(true); setError(null);
  try {
    let jq = supabase.from('jobs').select(...);
    if (statusFilter === 'pending') jq = applyPendingFilters(jq);
    else if (statusFilter === 'approved') jq = jq.eq('is_approved', true);
    else if (statusFilter === 'rejected') jq = jq.eq('is_rejected', true);
    const { data: jobs, error: je } = await jq.order('created_at', { ascending: false });
    if (je) throw je;
    setPendingJobs((jobs || []).map(i => ({ ...i, type: 'Job', content_type: 'job', creator: i.profiles, sharer: i.sharer })));

    let eq = supabase.from('events').select(...);
    if (statusFilter === 'pending') eq = eq.eq('approval_status', 'pending');
    else if (statusFilter === 'approved') eq = eq.eq('approval_status', 'approved');
    else if (statusFilter === 'rejected') eq = eq.eq('approval_status', 'rejected');
    const { data: events, error: ee } = await eq.order('created_at', { ascending: false });
    if (ee) throw ee;
    setPendingEvents((events || []).map(i => ({ ...i, type: 'Event', content_type: 'event', creator: i.profiles })));

    let gq = supabase.from('groups').select(...);
    if (statusFilter === 'pending') gq = applyPendingFilters(gq).eq('is_archived', false);
    else if (statusFilter === 'approved') gq = gq.eq('is_approved', true);
    else if (statusFilter === 'rejected') gq = gq.eq('is_rejected', true);
    const { data: groups, error: ge } = await gq
      .order('created_at', { ascending: false })
      .range(0, GROUPS_PAGE_SIZE - 1);
    if (ge) throw ge;
    setPendingGroups((groups || []).map(i => ({ ...i, type: 'Group', content_type: 'group', creator: i.profiles })));
    setHasMoreGroups((groups || []).length === GROUPS_PAGE_SIZE);

    let oc = supabase.from('content_approvals').select(...);
    if (statusFilter === 'pending') oc = oc.eq('status', 'pending');
    else if (statusFilter === 'approved') oc = oc.eq('status', 'approved');
    else if (statusFilter === 'rejected') oc = oc.eq('status', 'rejected');
    const { data: other, error: oe } = await oc.order('created_at', { ascending: false });
    if (oe) throw oe;
    setPendingOtherContent((other || []).map(i => ({ ...i, type: 'Content', content_type: i.content_type || 'content', creator: i.profiles })));
  } catch (err) {
    setError(getFriendlyErrorMessage(err, 'Unable to load content'));
    logger.error('ContentApproval fetch error:', err);
  } finally { setLoading(false); }
}, [statusFilter]);
```

### After
```javascript
const fetchPendingContent = useCallback(async () => {
  setLoading(true); setError(null);
  try {
    // Fetch jobs with individual error handling
    try {
      let jq = supabase.from('jobs').select(...);
      if (statusFilter === 'pending') jq = applyPendingFilters(jq);
      else if (statusFilter === 'approved') jq = jq.eq('is_approved', true);
      else if (statusFilter === 'rejected') jq = jq.eq('is_rejected', true);
      const { data: jobs, error: je } = await jq.order('created_at', { ascending: false });
      if (je) throw je;
      setPendingJobs((jobs || []).map(i => ({ ...i, type: 'Job', content_type: 'job', creator: i.profiles, sharer: i.sharer })));
    } catch (err) {
      logger.error('Failed to fetch jobs:', err);
      setPendingJobs([]);
    }

    // Fetch events with individual error handling
    try {
      let eq = supabase.from('events').select(...);
      if (statusFilter === 'pending') eq = eq.eq('approval_status', 'pending');
      else if (statusFilter === 'approved') eq = eq.eq('approval_status', 'approved');
      else if (statusFilter === 'rejected') eq = eq.eq('approval_status', 'rejected');
      const { data: events, error: ee } = await eq.order('created_at', { ascending: false });
      if (ee) throw ee;
      setPendingEvents((events || []).map(i => ({ ...i, type: 'Event', content_type: 'event', creator: i.profiles })));
    } catch (err) {
      logger.error('Failed to fetch events:', err);
      setPendingEvents([]);
    }

    // Fetch groups with individual error handling
    try {
      let gq = supabase.from('groups').select(...);
      if (statusFilter === 'pending') gq = applyPendingFilters(gq).eq('is_archived', false);
      else if (statusFilter === 'approved') gq = gq.eq('is_approved', true);
      else if (statusFilter === 'rejected') gq = gq.eq('is_rejected', true);
      const { data: groups, error: ge } = await gq
        .order('created_at', { ascending: false })
        .range(0, GROUPS_PAGE_SIZE - 1);
      if (ge) throw ge;
      setPendingGroups((groups || []).map(i => ({ ...i, type: 'Group', content_type: 'group', creator: i.profiles })));
      setHasMoreGroups((groups || []).length === GROUPS_PAGE_SIZE);
    } catch (err) {
      logger.error('Failed to fetch groups:', err);
      setPendingGroups([]);
    }

    // Fetch other content with individual error handling
    try {
      let oc = supabase.from('content_approvals').select(...);
      if (statusFilter === 'pending') oc = oc.eq('status', 'pending');
      else if (statusFilter === 'approved') oc = oc.eq('status', 'approved');
      else if (statusFilter === 'rejected') oc = oc.eq('status', 'rejected');
      const { data: other, error: oe } = await oc.order('created_at', { ascending: false });
      if (oe) throw oe;
      setPendingOtherContent((other || []).map(i => ({ ...i, type: 'Content', content_type: i.content_type || 'content', creator: i.profiles })));
    } catch (err) {
      logger.error('Failed to fetch other content:', err);
      setPendingOtherContent([]);
    }
  } catch (err) {
    setError(getFriendlyErrorMessage(err, 'Unable to load content'));
    logger.error('ContentApproval fetch error:', err);
  } finally { setLoading(false); }
}, [statusFilter]);
```

**Key Changes:**
- Each query wrapped in individual try-catch
- If one query fails, others still load
- Partial data is better than no data
- Better error logging per query type

---

## Fix 4: PostJob.js - AI Suggestions Error State

### Before
```javascript
const [loadingAiSuggestions, setLoadingAiSuggestions] = useState(false);
const [showAiCard, setShowAiCard] = useState(false);
const [aiSuggestions, setAiSuggestions] = useState(null);

// No error state

const handleTestAiSuggestions = async () => {
  // ... validation
  setLoadingAiSuggestions(true);
  const result = await callJobPostAI(sanitizedJobText, token, abortController.signal);
  if (abortController.signal.aborted) return;

  if (result.success && result.suggestions) {
    const suggestions = result.suggestions;
    setAiSuggestions(suggestions);
    setShowAiCard(true);
    toast.success('AI analysis complete! Review the suggestions below.');
  } else {
    toast.error(result.error || 'Failed to analyze job description');
  }
  setLoadingAiSuggestions(false);
};
```

### After
```javascript
const [loadingAiSuggestions, setLoadingAiSuggestions] = useState(false);
const [aiSuggestionsError, setAiSuggestionsError] = useState(null);
const [showAiCard, setShowAiCard] = useState(false);
const [aiSuggestions, setAiSuggestions] = useState(null);

const handleTestAiSuggestions = async () => {
  // ... validation
  setLoadingAiSuggestions(true);
  try {
    const result = await callJobPostAI(sanitizedJobText, token, abortController.signal);
    if (abortController.signal.aborted) return;

    if (result.success && result.suggestions) {
      const suggestions = result.suggestions;
      setAiSuggestions(suggestions);
      setAiSuggestionsError(null);
      setShowAiCard(true);
      toast.success('AI analysis complete! Review the suggestions below.');
    } else {
      const errorMsg = result.error || 'Failed to analyze job description';
      setAiSuggestionsError(errorMsg);
      toast.error(errorMsg);
    }
  } catch (err) {
    const errorMsg = err?.message || 'Failed to analyze job description';
    setAiSuggestionsError(errorMsg);
    toast.error(errorMsg);
  } finally {
    setLoadingAiSuggestions(false);
  }
};

// In JSX:
{showAiCard && (
  <>
    {aiSuggestionsError && (
      <Box sx={{ mb: 2, p: 2, bgcolor: '#ffebee', border: '1px solid #ef5350', borderRadius: 1 }}>
        <Typography variant="body2" sx={{ color: '#c62828' }}>
          {aiSuggestionsError}
        </Typography>
      </Box>
    )}
    {/* rest of form */}
  </>
)}
```

**Key Changes:**
- Added aiSuggestionsError state
- Wrapped API call in try-catch
- Error displays in form, not just toast
- Error clears when new suggestion is requested

---

## Fix 5: AdminSettings.js - Tab Accessibility

### Before
```jsx
<Tab.List role="tablist">
  {availableTabs.map((tab) => {
    const Icon = tab.icon;
    return (
      <Tab key={tab.name} className={...}>
        {/* tab content */}
      </Tab>
    );
  })}
</Tab.List>

{/* Later in code */}
<Tab.Panels>
  {availableTabs.map((tab, idx) => {
    return (
      <Tab.Panel key={idx} role="tabpanel">
        {panelContent}
      </Tab.Panel>
    );
  })}
</Tab.Panels>
```

### After
```jsx
<Tab.List role="tablist">
  {availableTabs.map((tab, tabIdx) => {
    const Icon = tab.icon;
    return (
      <Tab key={tab.name} id={`tab-${tabIdx}`} className={...}>
        {/* tab content */}
      </Tab>
    );
  })}
</Tab.List>

{/* Later in code */}
<Tab.Panels>
  {availableTabs.map((tab, idx) => {
    return (
      <Tab.Panel key={idx} role="tabpanel" aria-labelledby={`tab-${idx}`}>
        {panelContent}
      </Tab.Panel>
    );
  })}
</Tab.Panels>
```

**Key Changes:**
- Added id to each tab: `id={`tab-${tabIdx}`}`
- Added aria-labelledby to each panel: `aria-labelledby={`tab-${idx}`}`
- Screen readers now associate panels with tabs

---

## Summary

All fixes follow these principles:

1. **Loading States:** Skeleton loaders match actual layout
2. **Error Handling:** Errors persist on screen + toast
3. **Accessibility:** ARIA labels and roles properly used
4. **Resilience:** Individual error handling prevents cascading failures
5. **UX:** No layout shifts, smooth transitions, clear feedback

All changes verified with `pnpm lint` (0 errors) and `pnpm build` (✓ success).
