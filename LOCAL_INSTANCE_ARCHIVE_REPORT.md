# Local Instance Archive Report

## Verdict
SSOT_ESTABLISHED_ARCHIVE_COMPLETE

## Canonical Source of Truth
/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE
Branch: rescue/clean-product-snapshot-20260609
Remote: https://github.com/forgeashtechnologies-wq/Alumni-Standalone.git

## GitHub SSOT Status
main branch on GitHub now equals the rescue branch.
Forced push: rescue/clean-product-snapshot-20260609 -> main
Commit: f038789bc7e2fc577b87de41d2dcbdb7c7a3a4c6

## Tag
ssot-clean-rescue-20260609
Points to: f038789bc7e2fc577b87de41d2dcbdb7c7a3a4c6

## PR Note
The rescue branch was created as an orphan clean-room snapshot (no shared history with
old main). GitHub rejected a standard PR due to no common ancestor. Ashwin approved
force-pushing the rescue branch to replace main directly. The old main tip was
`e4d97ac` (refactor: remove AMET branding from product UI). The SSOT tag preserves
the rescue tip permanently regardless of future main changes.

## Archived Items

Archive folder: /Users/ashwin/Desktop/AI Projects/_OLD_ALUMNI_INSTANCES_ARCHIVE_20260609/

### Git Bundles Created
| Bundle | Size | Source |
|--------|------|--------|
| alumni-standalone.bundle | 44M | Alumni Standalone (old source repo, AMET-branded) |
| alumni-tenant.bundle | 39M | Alumni Tenant (tenant architecture) |

### Folders Moved to Archive
| Folder | Size (approx) | Reason |
|--------|--------------|--------|
| Alumni Standalone/ | ~1.9G | Old source repo, AMET branding, not SSOT |
| Alumni Tenant/ | ~large | Tenant architecture, not standalone |
| Alumni Standalone-74727f50/ | 36M | Old snapshot source copy |
| ForgeCircle_TRASH_REVIEW/ | 501M | Trash review archive |
| _NODE_MODULES_BACKUP_74727f50/ | ~large | Old node_modules backup |
| _ALUMNI_CONSOLIDATION_BACKUPS_20260609_024145/ | varies | Old consolidation backups |
| _DEVIN_EMPTY_TEST/ | tiny | Empty Devin test folder |

### Windsurf Worktrees Moved to Archive
Location: _OLD_ALUMNI_INSTANCES_ARCHIVE_20260609/windsurf-worktrees/
| Worktree | Size |
|----------|------|
| Alumni Standalone-74727f50 | 2.8G |
| Alumni Standalone-ad1f3533 | 761M |
| Alumni Standalone-c8b8d18f | 118M |

## Kept Protected (NOT Touched)
- /Users/ashwin/Desktop/AI Projects/Backup/ForgeCircle_EVIDENCE_VAULT — PRESENT, untouched
- /Users/ashwin/Desktop/AI Projects/Don't delete AMET Supabase backup — PRESENT, untouched
- /Users/ashwin/Desktop/AI Projects/_RESCUE_BACKUPS — PRESENT, untouched

## Not Permanently Deleted
Confirmed: no `rm -rf` was used. All moves used `mv`. Every old instance is recoverable
from the archive folder or from the git bundles. Nothing was permanently deleted.

## 7-Day Hold
Old instances are held in:
/Users/ashwin/Desktop/AI Projects/_OLD_ALUMNI_INSTANCES_ARCHIVE_20260609

Deletion eligible ONLY after all of the following:
- main is stable (confirmed: SSOT push verified)
- Preview smoke tests pass on Vercel deployment
- External secret rotation is completed (Supabase anon, service_role, Groq)
- Vercel environment variables updated with new keys
- Explicit human approval is given
- 7-day hold period has passed

## Remaining Manual Actions
1. Verify Vercel deployment picks up the new main (check Vercel dashboard).
2. Run preview smoke test on the deployed URL.
3. Rotate Supabase anon key (Supabase dashboard > Project Settings > API).
4. Rotate Supabase service_role key (Supabase dashboard > Project Settings > API).
5. Rotate Groq API key (console.groq.com > API Keys).
6. Update Vercel environment variables with new keys.
7. Re-run smoke tests on the updated preview.
8. After 7 days, if all stable, approve deletion of archived duplicates.
9. Run `npm audit fix` in frontend/ and landing-page/ to remediate dependency vulnerabilities.
10. Add missing notification triggers (backlog) in a future branch.
