/**
 * E2E Reset Script
 * Combines cleanup and seed into a single operation
 * Follows FORGECIRCLE_E2E_GOLDEN_DATA_CONTRACT.md
 *
 * Usage: This script is useful for CI/CD pipelines and manual test runs
 * where you want to start with a clean slate and fresh seed data.
 */

import { spawn } from 'child_process';
import path from 'path';

// Configuration
const E2E_RUN_ID = process.env.E2E_RUN_ID || `e2e-${Date.now()}`;

console.log(`[E2E Reset] Starting reset with E2E_RUN_ID: ${E2E_RUN_ID}`);

async function runScript(scriptName: string): Promise<void> {
  return new Promise((resolve, reject) => {
    const scriptPath = path.join(__dirname, `${scriptName}.ts`);
    
    // Use ts-node to run TypeScript files
    const child = spawn('npx', ['ts-node', scriptPath], {
      env: {
        ...process.env,
        E2E_RUN_ID,
        TS_NODE_PROJECT: path.join(__dirname, '../../tsconfig.e2e.json'),
      },
      stdio: 'inherit',
    });

    child.on('close', (code) => {
      if (code === 0) {
        resolve();
      } else {
        reject(new Error(`${scriptName} exited with code ${code}`));
      }
    });

    child.on('error', (err) => {
      reject(err);
    });
  });
}

async function main() {
  try {
    console.log('[E2E Reset] Step 1: Cleanup existing E2E data...');
    await runScript('e2eCleanup');
    
    console.log('[E2E Reset] Step 2: Seed fresh E2E data...');
    await runScript('e2eSeed');
    
    console.log('[E2E Reset] Reset completed successfully!');
    console.log(`[E2E Reset] E2E_RUN_ID: ${E2E_RUN_ID}`);
    
  } catch (error) {
    console.error('[E2E Reset] Reset failed:', error);
    process.exit(1);
  }
}

main();
