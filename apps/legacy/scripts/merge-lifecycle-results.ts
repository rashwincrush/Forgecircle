import * as fs from 'fs';
import * as path from 'path';

const OUT_DIR = path.resolve(__dirname, '../../reports/tmp/discovery');
const logs = [
  'lifecycle-jobs-v6.log',
  'lifecycle-events-v3.log',
  'lifecycle-mentorship-v2.log',
  'lifecycle-profile-v2.log',
  'lifecycle-groups-directory.log',
  'lifecycle-admin.log',
  'lifecycle-messaging-v2.log',
];

interface StepResult {
  step: string;
  status: 'pass' | 'fail' | 'blocked' | 'warning';
  detail: string;
  screenshot?: string;
  consoleErrors: string[];
  networkErrors: string[];
}

interface LifecycleResult {
  lifecycle: string;
  role: string;
  email: string;
  steps: StepResult[];
  overallStatus: 'pass' | 'fail' | 'partial';
  summary: string;
}

const allResults: LifecycleResult[] = [];

// Parse log files to extract lifecycle results
for (const log of logs) {
  const logPath = path.join(OUT_DIR, log);
  if (!fs.existsSync(logPath)) continue;
  const content = fs.readFileSync(logPath, 'utf-8');
  
  // Parse the log output to extract lifecycle results
  const lines = content.split('\n');
  let currentLifecycle = '';
  let currentRole = '';
  let currentEmail = '';
  let currentSteps: StepResult[] = [];
  let currentStatus: 'pass' | 'fail' | 'partial' = 'pass';
  
  for (const line of lines) {
    // Match lifecycle start: [lifecycle-name] Starting as Role...
    const startMatch = line.match(/\[(.+?)\] Starting as (.+?)\.\.\./);
    if (startMatch) {
      currentLifecycle = startMatch[1];
      currentRole = startMatch[2].toLowerCase().replace(/\s+/g, '_');
      currentSteps = [];
      continue;
    }
    
    // Match step results: ✓ [step] PASS — detail  or  ✗ [step] FAIL — detail  or  ⚠ [step] WARNING — detail
    const stepMatch = line.match(/[✓✗⚠⛔]\s+\[(.+?)\]\s+(PASS|FAIL|WARNING|BLOCKED)\s+—\s+(.+)/);
    if (stepMatch) {
      currentSteps.push({
        step: stepMatch[1],
        status: stepMatch[2].toLowerCase() as any,
        detail: stepMatch[3],
        consoleErrors: [],
        networkErrors: [],
      });
      continue;
    }
    
    // Match lifecycle end: ✓ LIFECYCLE: name [role] — STATUS: summary
    const endMatch = line.match(/[✓✗◐]\s+LIFECYCLE:\s+(.+?)\s+\[(.+?)\]\s+—\s+(PASS|FAIL|PARTIAL):\s+(.+)/);
    if (endMatch) {
      const lifecycle = endMatch[1];
      const role = endMatch[2];
      const status = endMatch[3].toLowerCase() as any;
      const summary = endMatch[4];
      
      // Map role to email
      const emailMap: Record<string, string> = {
        'employer': 'forgeash83@gmail.com',
        'student': 'forgeashtech@gmail.com',
        'alumni': 'forgeash320@gmail.com',
        'admin': 'rashwin.kumar0120@gmail.com',
        'super_admin': 'ashwinproject2024@gmail.com',
        'placement_officer': 'forgeashtech924@gmail.com',
      };
      
      allResults.push({
        lifecycle,
        role,
        email: emailMap[role] || '',
        steps: currentSteps,
        overallStatus: status,
        summary,
      });
      currentSteps = [];
      continue;
    }
  }
}

const outputPath = path.join(OUT_DIR, 'lifecycle-results-merged.json');
fs.writeFileSync(outputPath, JSON.stringify(allResults, null, 2));
console.log(`Merged ${allResults.length} lifecycle results to: ${outputPath}`);
console.log('\nSummary:');
for (const r of allResults) {
  const icon = r.overallStatus === 'pass' ? '✓' : r.overallStatus === 'fail' ? '✗' : '◐';
  console.log(`  ${icon} ${r.lifecycle} [${r.role}] — ${r.overallStatus.toUpperCase()}: ${r.summary}`);
}
