// Compute current frontend RPC contract coverage.
// Scans apps/web/src for .rpc('name') / supabase.rpc('name') calls,
// merges with the hardcoded rpcs.test.js contract list, and checks pg_proc.

const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');

const SRC_DIR = path.resolve(__dirname, '../apps/web/src');
const RPCS_TEST_FILE = path.resolve(__dirname, '../apps/web/src/api/__tests__/rpcs.test.js');

function walk(dir, out = []) {
  for (const entry of fs.readdirSync(dir)) {
    const full = path.join(dir, entry);
    if (fs.statSync(full).isDirectory()) {
      if (entry === 'node_modules' || entry === 'build' || entry === 'test-results') continue;
      walk(full, out);
    } else if (/\.(js|jsx|ts|tsx)$/.test(entry)) {
      out.push(full);
    }
  }
  return out;
}

function extractRpcs(text) {
  const names = new Set();
  // supabase.rpc('name', ...), supabase.rpc("name", ...), supabase.rpc(`name`, ...)
  const re1 = /supabase\s*\.\s*rpc\s*\(\s*['"`]([a-zA-Z_][a-zA-Z0-9_]*)['"`]/g;
  // .rpc('name', ...) used via a client variable
  const re2 = /\.\s*rpc\s*\(\s*['"`]([a-zA-Z_][a-zA-Z0-9_]*)['"`]/g;
  let m;
  while ((m = re1.exec(text))) names.add(m[1]);
  while ((m = re2.exec(text))) names.add(m[1]);
  return names;
}

function extractRpcsTestList(text) {
  const names = new Set();
  const re = /"([a-zA-Z_][a-zA-Z0-9_]*)"/g;
  let m;
  while ((m = re.exec(text))) names.add(m[1]);
  return names;
}

function getDbRpcs() {
  const out = execSync(
    `psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" -Atc "SELECT proname FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'public' AND p.prokind = 'f';"`,
    { encoding: 'utf8', maxBuffer: 50 * 1024 * 1024 }
  );
  return new Set(out.split(/\r?\n/).map(s => s.trim()).filter(Boolean));
}

const files = walk(SRC_DIR);
const sourceRpcs = new Set();
for (const f of files) {
  const text = fs.readFileSync(f, 'utf8');
  for (const name of extractRpcs(text)) {
    sourceRpcs.add(name);
  }
}

const testListRpcs = extractRpcsTestList(fs.readFileSync(RPCS_TEST_FILE, 'utf8'));

const dbRpcs = getDbRpcs();

const allUsed = new Set([...sourceRpcs, ...testListRpcs]);
const missing = new Set([...allUsed].filter(r => !dbRpcs.has(r)));
const present = new Set([...allUsed].filter(r => dbRpcs.has(r)));

console.log('Frontend RPC SSOT coverage (current):');
console.log('  Source-code .rpc() calls found:', sourceRpcs.size);
console.log('  Hardcoded rpcs.test.js list:', testListRpcs.size);
console.log('  Total unique RPCs referenced:', allUsed.size);
console.log('  Present in DB:', present.size);
console.log('  Missing in DB:', missing.size);
console.log('  Coverage:', ((present.size / allUsed.size) * 100).toFixed(1) + '%');
console.log('');
console.log('Missing RPCs (' + missing.size + '):');
for (const r of [...missing].sort()) {
  console.log('  - ' + r);
}
