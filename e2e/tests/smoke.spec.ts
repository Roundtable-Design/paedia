import { expect, test } from '@playwright/test';

import { gotoFlutterApp, waitForFlutterCanvas } from '../helpers/flutter-web';

test.describe('Paedia web smoke', () => {
  test.describe.configure({ mode: 'serial' });

  test('loads the app shell', async ({ page }) => {
    const response = await page.goto('/');
    expect(response?.ok()).toBeTruthy();

    await expect(page).toHaveTitle(/Paedia/i);
  });

  test('renders the Flutter web canvas', async ({ page }) => {
    await page.goto('/');
    await waitForFlutterCanvas(page);
  });

  test('takes a visual snapshot of the home screen', async ({ page }) => {
    test.skip(
      process.env.CI === 'true',
      'Visual snapshots run locally on darwin only',
    );
    await page.setViewportSize({ width: 390, height: 844 });
    await gotoFlutterApp(page, '/');
    await page.waitForTimeout(2_000);
    await expect(page).toHaveScreenshot('home-screen.png', {
      maxDiffPixelRatio: 0.05,
    });
  });
});
