import re, sys

source_path = 'apps/reports/draft_module_rpcs_consolidation.sql'
output_path = 'apps/reports/fix_remaining_v8.sql'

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

def extract_functions(content, names):
    pattern = r'(CREATE OR REPLACE FUNCTION\s+(?:"public"\.)?\(?"?)({})("?\)?)'.format('|'.join(re.escape(n) for n in names))
    matches = list(re.finditer(pattern, content, re.IGNORECASE))
    blocks = []
    for i, m in enumerate(matches):
        start = m.start()
        end = matches[i+1].start() if i+1 < len(matches) else len(content)
        blocks.append(content[start:end].rstrip())
    return blocks

with open(source_path, 'r') as f:
    content = f.read()

blocks = extract_functions(content, names)
with open(output_path, 'a') as f:
    f.write('\n\n-- Additional module RPCs missing after gap-closure v8 migration\n')
    for b in blocks:
        f.write('\n')
        f.write(b)
        f.write('\n')

print(f'Appended {len(blocks)} function blocks to {output_path}')
