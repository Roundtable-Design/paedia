#!/usr/bin/env node
/**
 * Build artifacts/test-run/report.json from step exit files and logs.
 */
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { execFileSync } from 'node:child_process';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const artifacts = join(root, 'artifacts', 'test-run');
mkdirSync(artifacts, { recursive: true });

const runId = process.env.RUN_ID ?? new Date().toISOString();
const failures = [];

function readExit(name) {
  const p = join(artifacts, `${name}.exit`);
  return existsSync(p) ? readFileSync(p, 'utf8').trim() : '0';
}

function tailLog(name, lines = 20) {
  const p = join(artifacts, `${name}.log`);
  if (!existsSync(p)) return '';
  return readFileSync(p, 'utf8').split('\n').slice(-lines).join('\n').slice(0, 500);
}

if (readExit('format') !== '0') {
  failures.push({
    suite: 'format',
    name: 'dart format',
    file: '.',
    message: 'Code is not formatted. Run: dart format .',
    artifacts: ['artifacts/test-run/format.log'],
  });
}

if (readExit('analyze') !== '0') {
  failures.push({
    suite: 'analyze',
    name: 'flutter analyze',
    file: 'lib/',
    message: tailLog('analyze', 15) || 'flutter analyze failed',
    artifacts: ['artifacts/test-run/analyze.log'],
  });
}

if (readExit('flutter-test') !== '0') {
  failures.push({
    suite: 'flutter',
    name: 'flutter test',
    file: 'test/',
    message: tailLog('flutter-test') || 'flutter test failed',
    artifacts: ['artifacts/test-run/flutter-test.log'],
  });
}

if (readExit('integration-test') !== '0') {
  failures.push({
    suite: 'integration',
    name: 'integration_test',
    file: 'test/integration/',
    message: tailLog('integration-test') || 'integration_test failed',
    artifacts: ['artifacts/test-run/integration-test.log'],
  });
}

const junitPath = join(artifacts, 'e2e-results.xml');
if (existsSync(junitPath)) {
  try {
    const e2eFailures = JSON.parse(
      execFileSync('node', [join(root, 'scripts', 'parse-junit-failures.mjs'), junitPath], {
        encoding: 'utf8',
      }),
    );
    failures.push(...e2eFailures);
  } catch {
    // ignore parse errors
  }
}

if (readExit('e2e') !== '0' && !failures.some((f) => f.suite === 'e2e')) {
  failures.push({
    suite: 'e2e',
    name: 'playwright test',
    file: 'e2e/',
    message: tailLog('e2e') || 'Playwright tests failed',
    artifacts: ['artifacts/test-run/e2e.log'],
  });
}

const report = {
  runId,
  passed: failures.length === 0,
  command: 'make ci-full',
  failures,
};

writeFileSync(join(artifacts, 'report.json'), JSON.stringify(report, null, 2));

if (report.passed) {
  console.log('All checks passed.');
  process.exit(0);
}
console.log(`Failures recorded in ${join(artifacts, 'report.json')}`);
process.exit(1);
