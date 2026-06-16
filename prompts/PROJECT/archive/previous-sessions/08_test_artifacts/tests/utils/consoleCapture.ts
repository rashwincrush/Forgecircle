import { Page } from '@playwright/test';

/**
 * FORGECIRCLE CONSOLE ERROR CAPTURE UTILITY
 * 
 * This utility captures and classifies console errors during Playwright tests.
 * It helps identify P0/P1/P2/P3 errors that occur during runtime testing.
 * 
 * Error Classification:
 * - P0: Crash, security, data leak
 * - P1: Core workflow broken
 * - P2: Degraded feature
 * - P3: Warning/noise
 */

export interface ConsoleError {
  type: string;
  text: string;
  level: 'P0' | 'P1' | 'P2' | 'P3';
  timestamp: number;
  url: string;
}

export interface ConsoleCaptureResult {
  errors: ConsoleError[];
  p0Count: number;
  p1Count: number;
  p2Count: number;
  p3Count: number;
  hasCriticalErrors: boolean;
}

/**
 * Classify console error by severity level
 */
function classifyError(errorText: string): 'P0' | 'P1' | 'P2' | 'P3' {
  const lowerText = errorText.toLowerCase();
  
  // P0: Critical errors that crash the app or expose security issues
  if (lowerText.match(/crash|security|data leak|unauthorized|forbidden|token|credential|secret|password/i)) {
    return 'P0';
  }
  
  // P1: Core workflow broken
  if (lowerText.match(/network error|failed to fetch|500|502|503|504|timeout|connection refused/i)) {
    return 'P1';
  }
  
  // P2: Degraded feature
  if (lowerText.match(/deprecated|warning|slow|performance|memory/i)) {
    return 'P2';
  }
  
  // P3: Warning/noise
  return 'P3';
}

/**
 * Capture console errors from a page
 */
export async function captureConsoleErrors(page: Page): Promise<ConsoleCaptureResult> {
  const errors: ConsoleError[] = [];
  
  // Listen for console messages
  page.on('console', msg => {
    const type = msg.type();
    const text = msg.text();
    const timestamp = Date.now();
    const url = page.url();
    
    // Only capture errors and warnings
    if (type === 'error' || type === 'warning') {
      const level = classifyError(text);
      
      errors.push({
        type,
        text,
        level,
        timestamp,
        url,
      });
    }
  });
  
  // Listen for page errors
  page.on('pageerror', error => {
    const text = error.message || error.toString();
    const timestamp = Date.now();
    const url = page.url();
    
    const level = classifyError(text);
    
    errors.push({
      type: 'pageerror',
      text,
      level,
      timestamp,
      url,
    });
  });
  
  // Listen for failed network requests
  page.on('requestfailed', request => {
    const text = `Network request failed: ${request.url()} - ${request.failure()?.errorText}`;
    const timestamp = Date.now();
    const url = page.url();
    
    const level = classifyError(text);
    
    errors.push({
      type: 'network',
      text,
      level,
      timestamp,
      url,
    });
  });
  
  // Listen for unhandled promise rejections
  page.on('console', msg => {
    const text = msg.text();
    if (text.toLowerCase().includes('unhandled promise rejection')) {
      const timestamp = Date.now();
      const url = page.url();
      
      const level = classifyError(text);
      
      errors.push({
        type: 'unhandledrejection',
        text,
        level,
        timestamp,
        url,
      });
    }
  });
  
  // Calculate statistics
  const p0Count = errors.filter(e => e.level === 'P0').length;
  const p1Count = errors.filter(e => e.level === 'P1').length;
  const p2Count = errors.filter(e => e.level === 'P2').length;
  const p3Count = errors.filter(e => e.level === 'P3').length;
  const hasCriticalErrors = p0Count > 0 || p1Count > 0;
  
  return {
    errors,
    p0Count,
    p1Count,
    p2Count,
    p3Count,
    hasCriticalErrors,
  };
}

/**
 * Assert no critical console errors
 */
export function assertNoCriticalErrors(result: ConsoleCaptureResult): void {
  if (result.hasCriticalErrors) {
    const criticalErrors = result.errors.filter(e => e.level === 'P0' || e.level === 'P1');
    const errorMessages = criticalErrors.map(e => `[${e.level}] ${e.type}: ${e.text}`).join('\n');
    throw new Error(
      `Critical console errors detected:\n${errorMessages}\n` +
      `P0 errors: ${result.p0Count}\n` +
      `P1 errors: ${result.p1Count}`
    );
  }
}

/**
 * Log console errors for debugging
 */
export function logConsoleErrors(result: ConsoleCaptureResult): void {
  if (result.errors.length === 0) {
    console.log('✅ No console errors captured');
    return;
  }
  
  console.log(`\n📊 Console Error Summary:`);
  console.log(`  P0 (Critical): ${result.p0Count}`);
  console.log(`  P1 (Core): ${result.p1Count}`);
  console.log(`  P2 (Degraded): ${result.p2Count}`);
  console.log(`  P3 (Warning): ${result.p3Count}`);
  console.log(`  Total: ${result.errors.length}\n`);
  
  if (result.p0Count > 0 || result.p1Count > 0) {
    console.log('🔴 Critical Errors:');
    result.errors
      .filter(e => e.level === 'P0' || e.level === 'P1')
      .forEach(e => {
        console.log(`  [${e.level}] ${e.type}: ${e.text}`);
        console.log(`    URL: ${e.url}`);
        console.log(`    Time: ${new Date(e.timestamp).toISOString()}`);
      });
  }
}

/**
 * Clear console error listeners
 */
export function clearConsoleErrorListeners(page: Page): void {
  page.removeAllListeners('console');
  page.removeAllListeners('pageerror');
  page.removeAllListeners('requestfailed');
}
