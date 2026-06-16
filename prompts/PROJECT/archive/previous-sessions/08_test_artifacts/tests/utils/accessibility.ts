import { Page, expect } from '@playwright/test';
import AxeBuilder from '@axe-core/playwright';

export async function checkA11y(page: Page, options?: { include?: string[]; exclude?: string[] }) {
  const builder = new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa']);

  if (options?.include?.length) {
    builder.include(options.include);
  }
  if (options?.exclude?.length) {
    options.exclude.forEach((sel) => builder.exclude(sel));
  }

  const results = await builder.analyze();

  const critical = results.violations.filter((v) =>
    ['critical', 'serious'].includes(v.impact as string)
  );

  expect(
    critical,
    `Accessibility violations (critical/serious):\n${critical
      .map((v) => `  [${v.impact}] ${v.id}: ${v.description}`)
      .join('\n')}`
  ).toHaveLength(0);
}
