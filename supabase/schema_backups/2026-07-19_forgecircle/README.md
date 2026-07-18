# ForgeCircle Schema Backup Attempt — 2026-07-19

## Status

Complete. A schema-only backup was produced from the linked ForgeCircle Supabase project.

## Connected Supabase project verified

| Field | Value |
|---|---|
| Project name | ForgeCircle |
| Project ref | `sjksibkuxvduuuvakwqx` |
| Region | `ap-south-1` |
| Status | `ACTIVE_HEALTHY` |
| Postgres | 17 |
| Public base tables | 222 |
| Public RLS policies | 658 |
| Public functions | 979 |

## Backup files

| File | Purpose |
|---|---|
| `full_linked_schema.sql` | Timestamped schema-only dump from linked ForgeCircle Supabase project |
| `../../main_schema.sql` | Canonical current main schema snapshot copied from the timestamped dump |

## Verification

| Check | Result |
|---|---|
| Dump file size | 2.4 MB |
| Dump file lines | 69,041 |
| Schema DDL statements matched by quick scan | 2,657 |

## Safe next step

Commit only the backup files unless Ashwin explicitly approves staging unrelated worktree changes.

## Guardrails

- Schema only; no data dump.
- Do not print DB URLs, service keys, JWTs, or passwords.
- Do not include unrelated dirty worktree files in the backup commit.
- Commit only the backup files after verifying the dump is non-empty.
