/**
 * ForgeCircle Comprehensive UI Test Runner
 * 
 * Runs all 13 manual tester personas sequentially through the UI.
 * Collects test results + UI/UX issues for later fixing.
 * 
 * Usage: node scripts/comprehensive-role-tests/run-all-tests.mjs
 */

import { printFinalSummary, getResults, getUiUxIssues, setPhase } from './ui-test-helpers.mjs';
import { runSuperAdminForwardTests } from './super-admin-forward.mjs';
import { runSuperAdminReverseTests } from './super-admin-reverse.mjs';
import { runAdminForwardTests } from './admin-forward.mjs';
import { runAdminReverseTests } from './admin-reverse.mjs';
import { runAlumniForwardTests } from './alumni-forward.mjs';
import { runAlumniReverseTests } from './alumni-reverse.mjs';
import { runStudentForwardTests } from './student-forward.mjs';
import { runStudentReverseTests } from './student-reverse.mjs';
import { runEmployerForwardTests } from './employer-forward.mjs';
import { runEmployerReverseTests } from './employer-reverse.mjs';
import { runPlacementForwardTests } from './placement-forward.mjs';
import { runPlacementReverseTests } from './placement-reverse.mjs';
import { runTenantAdminTests } from './tenant-admin.mjs';
import fs from 'fs';

async function main() {
  console.log('╔' + '═'.repeat(88) + '╗');
  console.log('║' + ' FORGECIRCLE COMPREHENSIVE UI TESTING — 13 MANUAL TESTER PERSONAS'.padEnd(88) + '║');
  console.log('║' + ' Testing all roles, all pages, all permissions, all UI/UX'.padEnd(88) + '║');
  console.log('╚' + '═'.repeat(88) + '╝');
  
  const startTime = Date.now();
  
  const testSuites = [
    { name: 'Super Admin Forward', fn: runSuperAdminForwardTests },
    { name: 'Super Admin Reverse', fn: runSuperAdminReverseTests },
    { name: 'Admin Forward', fn: runAdminForwardTests },
    { name: 'Admin Reverse', fn: runAdminReverseTests },
    { name: 'Alumni Forward', fn: runAlumniForwardTests },
    { name: 'Alumni Reverse', fn: runAlumniReverseTests },
    { name: 'Student Forward', fn: runStudentForwardTests },
    { name: 'Student Reverse', fn: runStudentReverseTests },
    { name: 'Employer Forward', fn: runEmployerForwardTests },
    { name: 'Employer Reverse', fn: runEmployerReverseTests },
    { name: 'Placement Forward', fn: runPlacementForwardTests },
    { name: 'Placement Reverse', fn: runPlacementReverseTests },
    { name: 'Tenant Admin', fn: runTenantAdminTests },
  ];
  
  for (const suite of testSuites) {
    console.log(`\n\n${'='.repeat(90)}`);
    console.log(`STARTING: ${suite.name}`);
    console.log(`${'='.repeat(90)}`);
    
    try {
      await suite.fn();
    } catch (error) {
      console.error(`FATAL ERROR in ${suite.name}: ${error.message}`);
      console.error(error);
    }
  }
  
  const elapsed = ((Date.now() - startTime) / 1000).toFixed(1);
  console.log(`\n\nTotal elapsed: ${elapsed}s`);
  
  // Print summary
  const summary = await printFinalSummary();
  
  // Save results to JSON
  const results = getResults();
  const uiUxIssues = getUiUxIssues();
  
  const report = {
    timestamp: new Date().toISOString(),
    elapsed_seconds: parseFloat(elapsed),
    summary,
    results,
    uiUxIssues,
  };
  
  const reportPath = 'scripts/comprehensive-role-tests/test-results.json';
  fs.writeFileSync(reportPath, JSON.stringify(report, null, 2));
  console.log(`\nResults saved to ${reportPath}`);
  console.log(`UI/UX issues: ${uiUxIssues.length} collected for fixing`);
}

main().catch(console.error);
