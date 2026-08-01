/**
 * PWA manifest validation tests.
 *
 * Validates that all role-scoped manifests meet the installability criteria:
 * - Valid JSON
 * - Required fields: name, short_name, start_url, display, icons
 * - At least one icon with purpose "any maskable" (Android adaptive icons)
 * - display is "standalone" (app-like experience)
 * - Theme color matches ForgeCircle brand (#2D9D7D)
 */
import fs from 'fs';
import path from 'path';

const PUBLIC_DIR = path.join(__dirname, '..', '..', '..', '..', 'public');

const ROLE_MANIFESTS = [
  'manifest.json',
  'manifest-alumni.json',
  'manifest-student.json',
  'manifest-employer.json',
  'manifest-admin.json',
  'manifest-platform_owner.json',
  'manifest-placement_officer.json',
];

const FORGE_CIRCLE_THEME_COLOR = '#2D9D7D';

describe.each(ROLE_MANIFESTS)('PWA manifest: %s', (filename) => {
  let manifest;

  beforeAll(() => {
    const filePath = path.join(PUBLIC_DIR, filename);
    const raw = fs.readFileSync(filePath, 'utf-8');
    manifest = JSON.parse(raw);
  });

  test('is valid JSON', () => {
    expect(typeof manifest).toBe('object');
    expect(manifest).not.toBeNull();
  });

  test('has required name field', () => {
    expect(manifest.name).toBeTruthy();
    expect(typeof manifest.name).toBe('string');
  });

  test('has required short_name field', () => {
    expect(manifest.short_name).toBeTruthy();
    expect(typeof manifest.short_name).toBe('string');
  });

  test('has start_url', () => {
    expect(manifest.start_url).toBeTruthy();
    expect(manifest.start_url).toMatch(/^\//);
  });

  test('has display standalone', () => {
    expect(manifest.display).toBe('standalone');
  });

  test('has ForgeCircle theme color', () => {
    expect(manifest.theme_color).toBe(FORGE_CIRCLE_THEME_COLOR);
  });

  test('has at least one maskable icon', () => {
    expect(manifest.icons).toBeDefined();
    expect(Array.isArray(manifest.icons)).toBe(true);
    expect(manifest.icons.length).toBeGreaterThan(0);

    const maskable = manifest.icons.filter(
      (icon) => icon.purpose && icon.purpose.includes('maskable')
    );
    expect(maskable.length).toBeGreaterThan(0);
  });

  test('has shortcuts array', () => {
    expect(manifest.shortcuts).toBeDefined();
    expect(Array.isArray(manifest.shortcuts)).toBe(true);
    expect(manifest.shortcuts.length).toBeGreaterThan(0);
  });

  test('has categories array', () => {
    expect(manifest.categories).toBeDefined();
    expect(Array.isArray(manifest.categories)).toBe(true);
  });
});

describe('Role-scoped manifest differentiation', () => {
  const manifests = {};
  beforeAll(() => {
    for (const f of ROLE_MANIFESTS) {
      manifests[f] = JSON.parse(
        fs.readFileSync(path.join(PUBLIC_DIR, f), 'utf-8')
      );
    }
  });

  test('default manifest starts at root', () => {
    expect(manifests['manifest.json'].start_url).toBe('/');
  });

  test('alumni manifest starts at alumni dashboard', () => {
    expect(manifests['manifest-alumni.json'].start_url).toBe('/alumni-dashboard');
  });

  test('each role manifest has a distinct start_url from default', () => {
    const defaultUrl = manifests['manifest.json'].start_url;
    const roleFiles = ROLE_MANIFESTS.filter((f) => f !== 'manifest.json');
    for (const f of roleFiles) {
      expect(manifests[f].start_url).not.toBe(defaultUrl);
    }
  });
});
