# ForgeCircle — Notion product identity

**Pinned repo:** `/Users/ashwin/Desktop/AI Projects/ForgeCircle`  
**Git origin:** `https://github.com/forgeashtechnologies-wq/Forgecircle.git`  
**Project ID:** `PROJ-FORGECIRCLE`  
**Trigger:** Any Notion read or write from a session scoped to this repository.

---

## 1. Product identity

This repository is the single source of truth for the **ForgeCircle** product. In the ForgeAsh Product Operating System (Notion), it is bound to:

| Field | Value |
|---|---|
| **Linked Product** | `ForgeCircle` |
| **Project ID** | `PROJ-FORGECIRCLE` |
| **ForgeAsh Product Operating System** | https://app.notion.com/p/3a181b95c23b819597beea603b352802 |
| **Notion Products page (ForgeCircle)** | https://app.notion.com/p/3a181b95c23b8109becee32d85e68b72 |
| **Supabase MCP Project** | MCP server name: `ForgeCircle`, Project ref: `sjksibkuxvduuuvakwqx`, URL: `https://sjksibkuxvduuuvakwqx.supabase.co` |

All Notion pages, databases, wikis, documents, comments, and mentions created from this repo must be created inside the ForgeCircle product scope.

The **Supabase MCP Project** field identifies this product's own Supabase project — the database that `notion-repo-scan` and other discovery skills should query for schema, RLS, feature catalog, and migration state. This is **not** Founder OS Supabase (`iltiotswqntfjiflkhzf`). Founder OS Supabase is exclusive to `notion-product-sync`'s session/work-order tracking and must never be touched by `notion-repo-scan`.

---

## 2. Allowed Notion domain

All Notion **app, page, database, wiki, and workspace links** produced in this repo must use the canonical domain:

```
https://app.notion.com/
```

### Allowed URL patterns

```
https://app.notion.com/p/{page-id}
https://app.notion.com/{workspace}/{page-title}-{page-id}
https://app.notion.com/databases/{database-id}
https://app.notion.com/{workspace}/all/{...}
```

### Forbidden URL patterns

Do **not** use any of the following when citing or linking to Notion content in this repo:

```
https://www.notion.so/...
https://notion.so/...
https://{workspace}.notion.site/...
https://{workspace}.notion.so/...
```

Rationale: `app.notion.com` is the current canonical Notion domain. Using older `notion.so` or workspace-subdomain variants creates drift, breaks deep-link consistency, and can confuse future agents or reviewers who follow these pins.

### Exception — MCP server endpoint

The Notion MCP server connection endpoint (`https://mcp.notion.com/mcp`) is **not** a user-facing Notion URL. It is the machine-to-machine bridge and is permitted for MCP configuration only. All human-readable or citation links still must use `https://app.notion.com/`.

---

## 3. Scope rule for all Notion writes

Every Notion operation initiated from this repository must satisfy **both** of these constraints:

1. **Linked Product value = `ForgeCircle`**  
   Do not tag, relate, or file content under any other product (e.g., ForgeEvents, ForgeScope, ForgeBuilder, FoundersOS).

2. **ForgeCircle product folder only**  
   Create pages/databases inside the ForgeCircle hierarchy under the ForgeAsh Product Operating System. Do not scatter ForgeCircle content into the global workspace, other product folders, or personal/private pages.

### Examples of disallowed writes

- Creating a page under `ForgeEvents / ...`
- Linking a database that belongs to `FoundersOS` or `LeadOps`
- Writing to a shared scratchpad or untriaged inbox that is not inside the ForgeCircle product tree
- Using a generic or ambiguous product label such as `forge` or `product` instead of `ForgeCircle`

---

## 4. Supabase MCP project binding

The `Supabase MCP Project` field in Section 1 is a hard binding. Skills that need to discover this product's database schema, RLS policies, feature catalog, or migration state must connect to the MCP server named there (`ForgeCircle`) and **only** that server.

- Do **not** substitute Founder OS Supabase for this product's own Supabase.
- Do **not** guess or default to any other Supabase connection if this MCP server is unavailable.
- If the MCP server named here is not loaded, **STOP** and report the missing connection rather than proceeding with a different database.

---

## 5. Agent enforcement

When an agent in this repository needs to write to Notion:

1. Read this pin first.
2. Confirm the target page/database is inside the ForgeCircle product scope.
3. Use `https://app.notion.com/` for every link that will be stored in code, docs, commit messages, handoffs, or chat output.
4. If a write cannot be scoped to ForgeCircle, abort the write and surface the blocker to the human.

When an agent needs to discover this product's database state:

1. Read this pin first.
2. Connect to the Supabase MCP server named in Section 1 (`ForgeCircle`).
3. Verify the connection via `get_project_url` — the returned URL must match `https://sjksibkuxvduuuvakwqx.supabase.co`.
4. If the URL does not match, **STOP** and report the mismatch.

---

## 6. Validation checklist

Before committing any Notion reference from this repo, verify:

- [ ] Link starts with `https://app.notion.com/`
- [ ] Linked Product is set to `ForgeCircle`
- [ ] Page/database lives under the ForgeCircle product folder
- [ ] No `notion.so`, `notion.site`, or workspace-subdomain variants are present
- [ ] MCP server URL (`https://mcp.notion.com/mcp`) is only used for MCP config, never as a citation link

Before any skill queries this product's Supabase database, verify:

- [ ] The MCP server name matches `ForgeCircle` (from Section 1)
- [ ] `get_project_url` returns `https://sjksibkuxvduuuvakwqx.supabase.co`
- [ ] No queries are directed at Founder OS Supabase (`iltiotswqntfjiflkhzf`)

---

## 7. Consequences of violation

A Notion write that fails these rules is a cross-product contamination risk. It can:

- Break product-specific searches and rollups in the ForgeAsh Product Operating System
- Misroute evidence, handoffs, or decisions into another product's workspace
- Corrupt automation that filters by `Linked Product = ForgeCircle`
- Cause future agents to operate on the wrong product context

A Supabase query that targets the wrong project is a cross-database contamination risk. It can:

- Discover schema or RLS state that belongs to a different product
- Produce a false module/workflow inventory that doesn't reflect this product's actual database
- Create Notion rows with incorrect `rls_verified` claims

Do not commit or push any reference that violates this pin.
