/**
 * Add i18n keys from a JSON file to all locale files.
 *
 * Usage:
 *   node scripts/add-locale-keys.js path/to/keys.json
 *
 * keys.json format:
 * {
 *   "namespace": {
 *     "keyName": {
 *       "en": "English string",
 *       "hi": "Hindi string",
 *       "ar": "Arabic string",
 *       "ta": "Tamil string",
 *       "bn": "Bengali string"
 *     }
 *   }
 * }
 */
const fs = require('fs');
const path = require('path');

const LOCALES_DIR = path.join(__dirname, '..', 'src', 'i18n', 'locales');
const LOCALES = ['en', 'hi', 'ar', 'ta', 'bn'];

const keysFile = process.argv[2];
if (!keysFile) {
  console.error('Usage: node scripts/add-locale-keys.js <keys.json>');
  process.exit(1);
}

const keysPath = path.resolve(keysFile);
if (!fs.existsSync(keysPath)) {
  console.error(`Keys file not found: ${keysPath}`);
  process.exit(1);
}

const NEW_KEYS = JSON.parse(fs.readFileSync(keysPath, 'utf8'));

let total = 0;
for (const loc of LOCALES) {
  const fp = path.join(LOCALES_DIR, `${loc}.json`);
  const c = JSON.parse(fs.readFileSync(fp, 'utf8'));
  let n = 0;
  for (const [ns, keys] of Object.entries(NEW_KEYS)) {
    if (!c[ns]) c[ns] = {};
    for (const [k, tr] of Object.entries(keys)) {
      if (!c[ns][k]) {
        c[ns][k] = tr[loc];
        n++;
      }
    }
  }
  fs.writeFileSync(fp, JSON.stringify(c, null, 2) + '\n', 'utf8');
  console.log(`✅ ${loc}: +${n}`);
  total += n;
}
console.log(`Total: ${total}`);
