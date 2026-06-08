# MCP TOOL COMMAND EXAMPLES v4

This file gives pseudo-command patterns for Devin/Windsurf-style live evidence. Exact syntax depends on your MCP server and AI agent environment.

---

## 1. General Rule

Never pretend MCP data was queried. If the tool is unavailable, say:

```text
MCP/live evidence is not available in this environment. I will proceed with repo/thread evidence and list what should be checked.
```

---

## 2. Debugging / Observability Examples

### Datadog or Sentry

```text
Query logs/errors for:
- service: [service-name]
- endpoint: [endpoint]
- time window: [start-end]
- user/session if known
- deployment version if known
```

Pseudo-call:

```text
mcp_call_tool: sentry.search_issues({ query: "upload 500", since: "2d" })
mcp_call_tool: datadog.query_logs({ service: "api", status: "error", endpoint: "/upload" })
```

### Vercel

```text
mcp_call_tool: vercel.get_deployments({ project: "app", limit: 5 })
mcp_call_tool: vercel.get_runtime_logs({ deployment: "latest", since: "2h" })
```

---

## 3. Supabase / Postgres Examples

```text
mcp_call_tool: supabase.get_logs({ source: "auth", since: "2h" })
mcp_call_tool: supabase.get_logs({ source: "storage", since: "2h" })
mcp_call_tool: postgres.query({ sql: "select ..." })
```

Checks:

- RLS policy per role/table
- storage bucket policy
- auth user role mapping
- failing function/trigger
- recent migration
- slow query plan

---

## 4. PostHog / Product Analytics Examples

```text
mcp_call_tool: posthog.get_funnel({ steps: ["signup", "profile_complete", "apply_job"] })
mcp_call_tool: posthog.search_sessions({ event: "upload_failed", since: "7d" })
mcp_call_tool: posthog.get_feature_flag_exposure({ flag: "new-upload-flow" })
```

Use PostHog for:

- drop-offs
- rage clicks
- session replay
- feature flag exposure
- UX confusion
- event failure trends

---

## 5. GitHub / Repo Examples

```text
mcp_call_tool: github.get_recent_commits({ branch: "main", limit: 20 })
mcp_call_tool: github.get_pull_requests({ state: "merged", since: "7d" })
mcp_call_tool: github.search_code({ query: "upload" })
```

Use with deployment times to find regressions.

---

## 6. Evidence Report Template

```markdown
## Live Evidence Used
| Source | Query | Result | Confidence Impact |
|---|---|---|---|
| Sentry | upload 500 since 2d | Found stack trace in storage upload | +High |
| Supabase | storage logs since 2d | RLS deny on bucket | +High |
| GitHub | commits since failure | No code change | +Medium |
```
