import type {
  FullConfig,
  Reporter,
  TestCase,
  TestResult,
} from '@playwright/test/reporter';
import * as Sentry from '@sentry/node';

class SentryReporter implements Reporter {
  private runId = new Date().toISOString();

  onBegin() {
    const dsn = process.env.SENTRY_DSN;
    if (!dsn) return;
    Sentry.init({
      dsn,
      environment: process.env.MONITORING_ENV ?? 'test',
      tracesSampleRate: 0,
    });
  }

  onTestEnd(test: TestCase, result: TestResult) {
    if (result.status === 'passed' || result.status === 'skipped') return;
    if (!process.env.SENTRY_DSN) return;

    const error = result.error ?? new Error(`Playwright test failed: ${test.title}`);
    Sentry.withScope((scope) => {
      scope.setTag('test_type', 'e2e');
      scope.setTag('test_name', test.title);
      scope.setTag('test_run_id', this.runId);
      scope.setExtra('file', test.location.file);
      scope.setExtra('line', test.location.line);
      if (result.attachments.length > 0) {
        scope.setExtra('attachments', result.attachments.map((a) => a.path ?? a.name));
      }
      Sentry.captureException(error);
    });
  }

  async onEnd() {
    if (process.env.SENTRY_DSN) {
      await Sentry.close(2000);
    }
  }
}

export default SentryReporter;
