import { expect, test } from '@playwright/test';

import { gotoFlutterApp } from '../helpers/flutter-web';

const ACTIVE_EMAIL = 'dev+paedia-active@round-table.co.uk';

test.describe('Paedia auth', () => {
  test.beforeEach(() => {
    test.skip(
      !process.env.TEST_ACCOUNT_PASSWORD,
      'Set TEST_ACCOUNT_PASSWORD in .env.test.local or CI secrets',
    );
  });

  test('signs in with dev active account', async ({ page }) => {
    await gotoFlutterApp(page, '/login');

    await page.getByRole('tab', { name: 'Log In' }).click();

    await page.getByRole('textbox', { name: 'Email' }).fill(ACTIVE_EMAIL);
    await page.getByRole('textbox', { name: 'Password' }).fill(process.env.TEST_ACCOUNT_PASSWORD!);
    await page.getByRole('button', { name: 'Sign In' }).click();

    await expect(page).not.toHaveURL(/\/login/, { timeout: 60_000 });

    const reflections = page.locator(
      '[flt-semantics-identifier="reflections_loading"], [flt-semantics-identifier="reflections_day_card"], [flt-semantics-identifier="nav_reflections"], [aria-label*="Reflections"]',
    );
    await expect(reflections.first()).toBeVisible({ timeout: 60_000 });
  });
});
