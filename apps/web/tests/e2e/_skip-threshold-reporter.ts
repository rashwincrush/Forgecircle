/**
 * SkipThresholdReporter — Playwright reporter that tracks E2E test skip rates.
 *
 * Problem (QA-003): 100+ instances of test.skip() in E2E specs due to missing
 * credentials. Tests silently skip, so critical bugs could reach production.
 *
 * This reporter counts total/skipped tests, prints a summary, and WARNS (does
 * not fail) when the skip rate exceeds a configurable threshold. Failing would
 * break CI until credentials are configured; warning surfaces the problem while
 * keeping CI green.
 *
 * Usage in playwright.config.ts:
 *   reporter: [
 *     ['list'],
 *     ['html', { open: 'never' }],
 *     ['./tests/e2e/_skip-threshold-reporter.ts', { threshold: 0.8 }],
 *   ],
 */

import type { Reporter, FullResult, TestCase, TestResult } from '@playwright/test/reporter';

interface SkippedTest {
  title: string;
  reason: string;
}

class SkipThresholdReporter implements Reporter {
  private skipped: SkippedTest[] = [];
  private total = 0;
  private threshold: number;

  constructor(options: { threshold?: number } = {}) {
    // threshold is a fraction (0.8 = 80%). Default 80%.
    this.threshold = options.threshold ?? 0.8;
  }

  onTestEnd(test: TestCase, result: TestResult): void {
    this.total++;
    if (result.status === 'skipped') {
      // Playwright records skip reasons as annotations of type 'skip'.
      const skipAnnotation = result.annotations.find((a) => a.type === 'skip');
      const reason = skipAnnotation?.description || 'unknown';
      this.skipped.push({ title: test.title, reason });
    }
  }

  onEnd(result: FullResult): void {
    const skipRate = this.total > 0 ? this.skipped.length / this.total : 0;
    const skipPct = (skipRate * 100).toFixed(1);
    const thresholdPct = (this.threshold * 100).toFixed(1);

    console.log('\n=== Skip Rate Report ===');
    console.log(`Total tests:  ${this.total}`);
    console.log(`Skipped tests: ${this.skipped.length}`);
    console.log(`Skip rate:    ${skipPct}%`);
    console.log(`Threshold:    ${thresholdPct}%`);

    if (this.skipped.length > 0) {
      console.log('\nSkipped tests:');
      for (const s of this.skipped) {
        console.log(`  - ${s.title}: ${s.reason}`);
      }
    }

    if (skipRate > this.threshold) {
      console.log(
        `\n⚠️  Skip rate (${skipPct}%) exceeds threshold (${thresholdPct}%). ` +
          'Configure E2E test credentials to reduce skipping. ' +
          'See AGENTS.md / .env.e2e.local for required environment variables.',
      );
      // Intentionally does NOT fail the run — failing would break CI until
      // credentials are configured. This is a warning-only gate so the team
      // is alerted without blocking development.
    } else {
      console.log(`\n✅ Skip rate (${skipPct}%) is within threshold (${thresholdPct}%).`);
    }
  }
}

export default SkipThresholdReporter;
