import { chromium, type FullConfig } from '@playwright/test';

/**
 * Warms the Flutter web build before tests run in parallel.
 * Playwright starts webServer after globalSetup, so this only runs when the
 * app is already served (PAEDIA_SKIP_WEB_SERVER or reuseExistingServer).
 */
export default async function globalSetup(config: FullConfig) {
  if (process.env.PAEDIA_SKIP_WEB_SERVER) {
    const baseURL = config.projects[0]?.use?.baseURL ?? 'http://localhost:7358';
    const browser = await chromium.launch();
    const page = await browser.newPage();
    try {
      await page.goto(String(baseURL));
      await page
        .locator('flutter-view, flt-glass-pane, canvas')
        .first()
        .waitFor({ state: 'visible', timeout: 120_000 });
    } finally {
      await browser.close();
    }
  }
}
