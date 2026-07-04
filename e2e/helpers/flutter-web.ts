import type { Page } from '@playwright/test';

/** Flutter web hides semantics until the user opts in. */
export async function enableFlutterAccessibility(page: Page) {
  const enable = page.locator('[aria-label="Enable accessibility"]');
  if (!(await enable.count())) return;

  await page.evaluate(() => {
    const button = document.querySelector('[aria-label="Enable accessibility"]');
    button?.dispatchEvent(new MouseEvent('click', { bubbles: true }));
  });
  await page.waitForTimeout(300);
}

export async function waitForFlutterCanvas(page: Page, timeout = 120_000) {
  await page
    .locator('flutter-view, flt-glass-pane, canvas')
    .first()
    .waitFor({ state: 'visible', timeout });
}

export async function gotoFlutterApp(page: Page, path = '/') {
  await page.goto(path);
  await waitForFlutterCanvas(page);
  await enableFlutterAccessibility(page);
}
