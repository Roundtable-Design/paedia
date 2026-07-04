import { defineConfig, devices } from '@playwright/test';

const baseURL = process.env.PAEDIA_WEB_URL ?? 'http://localhost:7358';
const sentryDsn = process.env.SENTRY_DSN ?? '';
const monitoringEnv = process.env.MONITORING_ENV ?? 'test';

export default defineConfig({
  testDir: './tests',
  globalSetup: './global-setup.ts',
  fullyParallel: false,
  workers: 1,
  timeout: 120_000,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 2 : 0,
  reporter: [
    ['list'],
    ['./reporters/sentry-reporter.ts'],
    ['html', { open: 'never', outputFolder: 'playwright-report' }],
    ['junit', { outputFile: '../artifacts/test-run/e2e-results.xml' }],
  ],
  use: {
    baseURL,
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
  },
  projects: [
    {
      name: 'chromium',
      use: { ...devices['Desktop Chrome'] },
    },
  ],
  webServer: process.env.PAEDIA_SKIP_WEB_SERVER
    ? undefined
    : {
        command:
          `cd .. && flutter run -d web-server --web-port=7358 --web-hostname=localhost ` +
          `--dart-define=SENTRY_DSN=${sentryDsn} ` +
          `--dart-define=MONITORING_ENV=${monitoringEnv}`,
        url: baseURL,
        reuseExistingServer: !process.env.CI,
        timeout: 120_000,
      },
});
