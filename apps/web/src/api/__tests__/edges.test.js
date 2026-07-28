// Auto-generated contract coverage test: verifies each Edge Function has a directory.
import { existsSync } from 'fs';
import { resolve } from 'path';

const functionsDir = resolve(__dirname, '../../../../../supabase/functions');

const edges = [
  "check-job-fit",
  "find-mentor-match",
  "founder-roleplay-swap",
  "generate-profile",
  "import-processor",
  "send-templated-email",
  "tone-rewrite"
];

describe('Edge function contract definitions', () => {
  test.each(edges)('%s has a supabase/functions directory', (name) => {
    const dir = resolve(functionsDir, name);
    expect(existsSync(dir)).toBe(true);
  });
});
