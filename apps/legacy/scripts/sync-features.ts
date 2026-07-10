/**
 * sync-features.ts — Feature Manifest Sync Script
 *
 * Reads all manifest.json files from src/features/<module>/manifest.json,
 * validates them against manifest.schema.json, cross-checks dependencies,
 * and upserts them into the feature_catalog, feature_dependencies, and
 * feature_role_permissions tables.
 *
 * Usage:
 *   npx ts-node scripts/sync-features.ts             # validate + sync to DB
 *   npx ts-node scripts/sync-features.ts --validate   # validate only, no DB writes
 *
 * Exit codes:
 *   0 = success
 *   1 = validation error (missing deps, bad schema, etc.)
 *   2 = DB error (only in sync mode)
 */

/// <reference types="node" />

import * as fs from 'fs';
import * as path from 'path';
import * as crypto from 'crypto';
import { createClient, SupabaseClient } from '@supabase/supabase-js';

// ─── Types ───────────────────────────────────────────────────────────────────

interface ManifestDependency {
  depends_on: string;
  type: 'requires' | 'recommends' | 'conflicts_with' | 'unsafe_without';
  notes?: string;
}

interface ManifestRolePermission {
  role: string;
  permission: string;
}

interface ManifestBackendBindings {
  tables?: string[];
  rpcs?: string[];
  rls_verified?: boolean;
}

interface ManifestSidebar {
  group_id: string;
  label: string;
  icon?: string;
  flag_key: string;
}

interface FeatureManifest {
  feature_key: string;
  module: string;
  submodule?: string | null;
  display_name: string;
  description?: string;
  routes: string[];
  sidebar?: ManifestSidebar;
  roles_permissions?: ManifestRolePermission[];
  dependencies?: ManifestDependency[];
  backend_bindings?: ManifestBackendBindings;
  flags?: string[];
  readiness_status: 'planned' | 'in_progress' | 'ready' | 'deprecated' | 'unknown';
}

interface ValidationError {
  file: string;
  message: string;
}

// ─── Constants ───────────────────────────────────────────────────────────────

const FEATURES_DIR = path.resolve(__dirname, '..', 'src', 'features');
const SCHEMA_PATH = path.join(FEATURES_DIR, 'manifest.schema.json');
const VALIDATE_ONLY = process.argv.includes('--validate');

// ─── Step 1: Load and validate schema ────────────────────────────────────────

function loadSchema(): object {
  if (!fs.existsSync(SCHEMA_PATH)) {
    console.error(`FATAL: Schema file not found at ${SCHEMA_PATH}`);
    process.exit(1);
  }
  return JSON.parse(fs.readFileSync(SCHEMA_PATH, 'utf8'));
}

// ─── Step 2: Discover all manifest files ─────────────────────────────────────

function discoverManifests(): { manifest: FeatureManifest; filePath: string; relPath: string }[] {
  if (!fs.existsSync(FEATURES_DIR)) {
    console.error(`FATAL: Features directory not found at ${FEATURES_DIR}`);
    process.exit(1);
  }

  const results: { manifest: FeatureManifest; filePath: string; relPath: string }[] = [];
  const entries = fs.readdirSync(FEATURES_DIR, { withFileTypes: true });

  for (const entry of entries) {
    if (!entry.isDirectory()) continue;
    const manifestPath = path.join(FEATURES_DIR, entry.name, 'manifest.json');
    if (!fs.existsSync(manifestPath)) continue;

    const raw = fs.readFileSync(manifestPath, 'utf8');
    let parsed: FeatureManifest;
    try {
      parsed = JSON.parse(raw);
    } catch (e: any) {
      console.error(`FAIL: ${manifestPath} — invalid JSON: ${e.message}`);
      process.exit(1);
    }

    const relPath = path.relative(path.resolve(__dirname, '..'), manifestPath);
    results.push({ manifest: parsed, filePath: manifestPath, relPath });
  }

  return results;
}

// ─── Step 3: Validate manifests against schema ───────────────────────────────

function validateAgainstSchema(
  manifests: { manifest: FeatureManifest; filePath: string; relPath: string }[],
  schema: object
): ValidationError[] {
  // Use Ajv dynamically (it's a dependency of the app)
  // eslint-disable-next-line @typescript-eslint/no-var-requires
  const Ajv = require('ajv');
  const ajv = new Ajv({ allErrors: true });
  const validate = ajv.compile(schema);
  const errors: ValidationError[] = [];

  for (const { manifest, relPath } of manifests) {
    const valid = validate(manifest);
    if (!valid) {
      for (const err of validate.errors || []) {
        errors.push({
          file: relPath,
          message: `${err.instancePath || '(root)'}: ${err.message}`,
        });
      }
    }
  }

  return errors;
}

// ─── Step 4: Cross-check dependencies resolve ────────────────────────────────

function validateDependencies(
  manifests: { manifest: FeatureManifest; filePath: string; relPath: string }[]
): ValidationError[] {
  const errors: ValidationError[] = [];
  const knownKeys = new Set(manifests.map(m => m.manifest.feature_key));

  for (const { manifest, relPath } of manifests) {
    if (!manifest.dependencies) continue;
    for (const dep of manifest.dependencies) {
      // Only 'requires' dependencies must resolve to a registered feature_key.
      // 'recommends', 'conflicts_with', and 'unsafe_without' may reference
      // features that aren't yet registered as manifests (e.g., messaging_enabled
      // exists as a feature flag but doesn't have a manifest file yet).
      if (dep.type === 'requires' && !knownKeys.has(dep.depends_on)) {
        errors.push({
          file: relPath,
          message: `required dependency "${dep.depends_on}" does not match any registered feature_key`,
        });
      }
    }
  }

  return errors;
}

// ─── Step 5: Check for circular dependencies ─────────────────────────────────

function detectCircularDependencies(
  manifests: { manifest: FeatureManifest; filePath: string; relPath: string }[]
): ValidationError[] {
  const errors: ValidationError[] = [];
  const graph = new Map<string, string[]>();

  for (const { manifest } of manifests) {
    const deps = (manifest.dependencies || [])
      .filter(d => d.type === 'requires')
      .map(d => d.depends_on);
    graph.set(manifest.feature_key, deps);
  }

  function hasCycle(node: string, visited: Set<string>, stack: Set<string>): boolean {
    if (stack.has(node)) return true;
    if (visited.has(node)) return false;
    visited.add(node);
    stack.add(node);
    const deps = graph.get(node) || [];
    for (const dep of deps) {
      if (hasCycle(dep, visited, stack)) return true;
    }
    stack.delete(node);
    return false;
  }

  const visited = new Set<string>();
  for (const key of graph.keys()) {
    if (hasCycle(key, visited, new Set())) {
      errors.push({
        file: '(dependency graph)',
        message: `circular dependency detected involving "${key}"`,
      });
    }
  }

  return errors;
}

// ─── Step 6: Check for duplicate feature_keys ────────────────────────────────

function validateNoDuplicates(
  manifests: { manifest: FeatureManifest; filePath: string; relPath: string }[]
): ValidationError[] {
  const errors: ValidationError[] = [];
  const seen = new Map<string, string>();

  for (const { manifest, relPath } of manifests) {
    if (seen.has(manifest.feature_key)) {
      errors.push({
        file: relPath,
        message: `duplicate feature_key "${manifest.feature_key}" (also in ${seen.get(manifest.feature_key)})`,
      });
    } else {
      seen.set(manifest.feature_key, relPath);
    }
  }

  return errors;
}

// ─── Step 7: Compute checksum ────────────────────────────────────────────────

function computeChecksum(filePath: string): string {
  const content = fs.readFileSync(filePath);
  return crypto.createHash('sha256').update(content).digest('hex').substring(0, 16);
}

// ─── Step 8: Sync to database ────────────────────────────────────────────────

async function syncToDatabase(
  manifests: { manifest: FeatureManifest; filePath: string; relPath: string }[]
): Promise<void> {
  const supabaseUrl = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL;
  const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY || process.env.REACT_APP_SUPABASE_SERVICE_KEY;

  if (!supabaseUrl || !serviceKey) {
    console.error('ERROR: Missing Supabase credentials for sync mode.');
    console.error('Set REACT_APP_SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY environment variables.');
    process.exit(2);
  }

  const client: SupabaseClient = createClient(supabaseUrl, serviceKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  // ─── Pre-sync: create stubs for dependency targets that don't have manifests ──
  // This ensures FK constraints on feature_dependencies are satisfied even when
  // a manifest declares a 'recommends' dep on a feature that hasn't been formally
  // registered yet (e.g., messaging_enabled exists as a flag but has no manifest).
  const manifestKeys = new Set(manifests.map(m => m.manifest.feature_key));
  const stubKeys: string[] = [];
  for (const { manifest } of manifests) {
    if (!manifest.dependencies) continue;
    for (const dep of manifest.dependencies) {
      if (!manifestKeys.has(dep.depends_on)) {
        stubKeys.push(dep.depends_on);
      }
    }
  }

  if (stubKeys.length > 0) {
    console.log(`\nCreating ${stubKeys.length} stub entry/entries for unregistered dependency targets...`);
    for (const key of [...new Set(stubKeys)]) {
      const { error: stubError } = await client
        .from('feature_catalog')
        .upsert({
          feature_key: key,
          module: key.replace(/_enabled$/, ''),
          display_name: key.replace(/_/g, ' ').replace(/\b\w/g, c => c.toUpperCase()),
          description: `Stub entry — manifest not yet written. Referenced as a dependency by another feature.`,
          routes: [],
          flag_key: key,
          backend_bindings: {},
          readiness_status: 'unknown',
          source_manifest_path: '(stub — no manifest file yet)',
          manifest_checksum: null,
        }, { onConflict: 'feature_key' });

      if (stubError) {
        console.error(`DB ERROR: Failed to create stub for ${key}: ${stubError.message}`);
        process.exit(2);
      }
      console.log(`  STUB: ${key} (readiness: unknown)`);
    }
  }

  for (const { manifest, filePath, relPath } of manifests) {
    const checksum = computeChecksum(filePath);

    // Upsert feature_catalog
    const { error: catError } = await client
      .from('feature_catalog')
      .upsert({
        feature_key: manifest.feature_key,
        module: manifest.module,
        display_name: manifest.display_name,
        description: manifest.description || null,
        routes: manifest.routes,
        flag_key: manifest.sidebar?.flag_key || manifest.flags?.[0] || null,
        backend_bindings: manifest.backend_bindings || {},
        readiness_status: manifest.readiness_status,
        source_manifest_path: relPath,
        manifest_checksum: checksum,
      }, { onConflict: 'feature_key' });

    if (catError) {
      console.error(`DB ERROR: Failed to upsert feature_catalog for ${manifest.feature_key}: ${catError.message}`);
      process.exit(2);
    }

    // Sync dependencies: delete old, insert new
    const { error: depDeleteError } = await client
      .from('feature_dependencies')
      .delete()
      .eq('feature_key', manifest.feature_key);

    if (depDeleteError) {
      console.error(`DB ERROR: Failed to delete old dependencies for ${manifest.feature_key}: ${depDeleteError.message}`);
      process.exit(2);
    }

    if (manifest.dependencies && manifest.dependencies.length > 0) {
      const depRows = manifest.dependencies.map(d => ({
        feature_key: manifest.feature_key,
        depends_on_feature_key: d.depends_on,
        dependency_type: d.type,
        notes: d.notes || null,
      }));
      const { error: depError } = await client
        .from('feature_dependencies')
        .insert(depRows);
      if (depError) {
        console.error(`DB ERROR: Failed to insert dependencies for ${manifest.feature_key}: ${depError.message}`);
        process.exit(2);
      }
    }

    // Sync role permissions: delete old, insert new
    const { error: permDeleteError } = await client
      .from('feature_role_permissions')
      .delete()
      .eq('feature_key', manifest.feature_key);

    if (permDeleteError) {
      console.error(`DB ERROR: Failed to delete old role permissions for ${manifest.feature_key}: ${permDeleteError.message}`);
      process.exit(2);
    }

    if (manifest.roles_permissions && manifest.roles_permissions.length > 0) {
      const permRows = manifest.roles_permissions.map(r => ({
        feature_key: manifest.feature_key,
        role: r.role,
        permission_key: r.permission,
      }));
      const { error: permError } = await client
        .from('feature_role_permissions')
        .insert(permRows);
      if (permError) {
        console.error(`DB ERROR: Failed to insert role permissions for ${manifest.feature_key}: ${permError.message}`);
        process.exit(2);
      }
    }

    console.log(`  SYNCED: ${manifest.feature_key} (deps: ${manifest.dependencies?.length || 0}, perms: ${manifest.roles_permissions?.length || 0})`);
  }
}

// ─── Main ────────────────────────────────────────────────────────────────────

async function main() {
  console.log('═══════════════════════════════════════════════════════════════');
  console.log(`  Feature Manifest ${VALIDATE_ONLY ? 'Validation' : 'Sync'}`);
  console.log('═══════════════════════════════════════════════════════════════');

  // Step 1: Load schema
  const schema = loadSchema();
  console.log(`Schema loaded: ${SCHEMA_PATH}`);

  // Step 2: Discover manifests
  const manifests = discoverManifests();
  console.log(`Discovered ${manifests.length} manifest(s):`);
  manifests.forEach(m => console.log(`  - ${m.relPath} (${m.manifest.feature_key})`));

  if (manifests.length === 0) {
    console.error('ERROR: No manifests found.');
    process.exit(1);
  }

  // Step 3: Validate against schema
  console.log('\nValidating against schema...');
  const schemaErrors = validateAgainstSchema(manifests, schema);

  // Step 4: Validate no duplicate feature_keys
  console.log('Checking for duplicate feature_keys...');
  const dupErrors = validateNoDuplicates(manifests);

  // Step 5: Validate dependencies resolve
  console.log('Cross-checking dependencies...');
  const depErrors = validateDependencies(manifests);

  // Step 6: Detect circular dependencies
  console.log('Detecting circular dependencies...');
  const cycleErrors = detectCircularDependencies(manifests);

  // Aggregate errors
  const allErrors = [...schemaErrors, ...dupErrors, ...depErrors, ...cycleErrors];

  if (allErrors.length > 0) {
    console.error(`\n❌ VALIDATION FAILED — ${allErrors.length} error(s):`);
    for (const err of allErrors) {
      console.error(`  • ${err.file}: ${err.message}`);
    }
    process.exit(1);
  }

  console.log(`\n✅ VALIDATION PASSED — ${manifests.length} manifest(s) valid`);

  // Print summary
  console.log('\nSummary:');
  for (const { manifest } of manifests) {
    const depCount = manifest.dependencies?.length || 0;
    const permCount = manifest.roles_permissions?.length || 0;
    const routeCount = manifest.routes.length;
    console.log(`  ${manifest.feature_key}: ${manifest.readiness_status} | ${routeCount} routes | ${depCount} deps | ${permCount} perms`);
  }

  // Step 7: Sync to DB (unless --validate)
  if (VALIDATE_ONLY) {
    console.log('\n--validate mode: skipping DB sync.');
    console.log('Done.');
    return;
  }

  console.log('\nSyncing to database...');
  await syncToDatabase(manifests);
  console.log('\n✅ SYNC COMPLETE.');
}

main().catch(err => {
  console.error('FATAL:', err);
  process.exit(1);
});
