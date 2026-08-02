import re

source_path = 'apps/reports/draft_module_rpcs_consolidation.sql'
output_path = 'apps/reports/fix_remaining_v8_clean.sql'

names = [
    'admin_create_invitation',
    'admin_resend_invitation',
    'admin_revoke_invitation',
    'approve_super_admin_change',
    'check_account_lockout',
    'check_password_history',
    'confirm_event_payment',
    'get_user_sessions',
    'submit_event_feedback',
    'upsert_my_achievement',
    'validate_invitation_token',
    'verify_event_payment',
]

with open(source_path, 'r') as f:
    lines = f.readlines()

# Find line numbers for all CREATE OR REPLACE FUNCTION starts
create_re = re.compile(r'^CREATE OR REPLACE FUNCTION\s+', re.IGNORECASE)
starts = [(i, line) for i, line in enumerate(lines) if create_re.match(line)]

# Build map of function name (unquoted) to start index
name_map = {}
for idx, (i, line) in enumerate(starts):
    # next few lines may have signature; look for name after FUNCTION
    m = re.search(r'CREATE OR REPLACE FUNCTION\s+(?:"public"|public)\s*\.\s*"?([a-zA-Z_][a-zA-Z0-9_]*)"?\s*[\(:]', line, re.IGNORECASE)
    if not m:
        # Try next lines
        block = ''.join(lines[i:min(i+5, len(lines))])
        m = re.search(r'CREATE OR REPLACE FUNCTION\s+(?:"public"|public)\s*\.\s*"?([a-zA-Z_][a-zA-Z0-9_]*)"?\s*[\(:]', block, re.IGNORECASE)
    if m:
        name = m.group(1)
        end = starts[idx+1][0] if idx+1 < len(starts) else len(lines)
        name_map[name] = (i, end)

out_blocks = []
for n in names:
    if n not in name_map:
        print(f'Warning: {n} not found')
        continue
    start, end = name_map[n]
    out_blocks.append(''.join(lines[start:end]))

with open(output_path, 'w') as f:
    f.write('-- Missing module RPCs extracted from draft_module_rpcs_consolidation.sql\n\n')
    for b in out_blocks:
        f.write(b)
        f.write('\n')

print(f'Wrote {len(out_blocks)} function blocks to {output_path}')
