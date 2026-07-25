/**
 * Service worker validation tests.
 *
 * Reads the sw.js file and validates that it contains the required
 * PWA service worker patterns:
 * - install event listener with precache
 * - activate event listener with cache cleanup
 * - fetch event listener with offline fallback
 * - offline.html in precache list
 * - Cache name is versioned
 */
import fs from 'fs';
import path from 'path';

const SW_PATH = path.join(__dirname, '..', '..', '..', '..', 'public', 'sw.js');

describe('PWA service worker (sw.js)', () => {
  let swContent;

  beforeAll(() => {
    swContent = fs.readFileSync(SW_PATH, 'utf-8');
  });

  test('file exists and is non-empty', () => {
    expect(swContent.length).toBeGreaterThan(100);
  });

  test('has install event listener with precache', () => {
    expect(swContent).toMatch(/addEventListener\s*\(\s*['"]install['"]/);
    expect(swContent).toMatch(/caches\.open/);
    expect(swContent).toMatch(/cache\.addAll/);
  });

  test('has activate event listener with cache cleanup', () => {
    expect(swContent).toMatch(/addEventListener\s*\(\s*['"]activate['"]/);
    expect(swContent).toMatch(/caches\s*\.\s*keys/);
  });

  test('has fetch event listener with offline fallback', () => {
    expect(swContent).toMatch(/addEventListener\s*\(\s*['"]fetch['"]/);
    expect(swContent).toMatch(/offline\.html/);
  });

  test('has versioned cache name', () => {
    expect(swContent).toMatch(/CACHE_NAME\s*=\s*['"]forgecircle-pwa-v\d+['"]/);
  });

  test('precaches offline.html', () => {
    expect(swContent).toMatch(/['"]\/offline\.html['"]/);
  });

  test('precaches manifest.json', () => {
    expect(swContent).toMatch(/['"]\/manifest\.json['"]/);
  });

  test('has skipWaiting on install', () => {
    expect(swContent).toMatch(/skipWaiting/);
  });

  test('has clients.claim on activate', () => {
    expect(swContent).toMatch(/clients\.claim/);
  });

  test('bypasses non-origin requests (Supabase, analytics)', () => {
    expect(swContent).toMatch(/shouldBypass/);
    expect(swContent).toMatch(/url\.origin/);
  });

  test('uses network-first for navigation requests', () => {
    expect(swContent).toMatch(/mode\s*===\s*['"]navigate['"]/);
    expect(swContent).toMatch(/network.first|fetch.*then.*cache|network-first/i);
  });
});

describe('PWA offline fallback page (offline.html)', () => {
  let offlineContent;

  beforeAll(() => {
    offlineContent = fs.readFileSync(
      path.join(__dirname, '..', '..', '..', '..', 'public', 'offline.html'),
      'utf-8'
    );
  });

  test('file exists and is non-empty', () => {
    expect(offlineContent.length).toBeGreaterThan(100);
  });

  test('has ForgeCircle theme color meta', () => {
    expect(offlineContent).toMatch(/theme-color.*#2D9D7D/i);
  });

  test('has retry button', () => {
    expect(offlineContent).toMatch(/window\.location\.reload/);
    expect(offlineContent).toMatch(/<button/i);
  });

  test('has offline heading', () => {
    expect(offlineContent).toMatch(/offline/i);
  });

  test('is valid HTML5', () => {
    expect(offlineContent).toMatch(/<!doctype html>/i);
  });
});
