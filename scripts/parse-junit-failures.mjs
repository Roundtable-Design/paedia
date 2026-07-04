#!/usr/bin/env node
/**
 * Parse JUnit XML and emit JSON failure array for report.json.
 */
import { readFileSync } from 'node:fs';

const path = process.argv[2];
if (!path) {
  console.log('[]');
  process.exit(0);
}

const xml = readFileSync(path, 'utf8');
const failures = [];

const caseRe = /<testcase[^>]*name="([^"]*)"[^>]*(?:classname="([^"]*)")?[^>]*>([\s\S]*?)<\/testcase>/g;
let match;
while ((match = caseRe.exec(xml)) !== null) {
  const [, name, classname, body] = match;
  if (!body.includes('<failure') && !body.includes('<error')) continue;
  const msgMatch = body.match(/<failure[^>]*>([\s\S]*?)<\/failure>/) ||
    body.match(/<error[^>]*>([\s\S]*?)<\/error>/);
  const message = (msgMatch?.[1] ?? 'test failed').replace(/<[^>]+>/g, '').trim().slice(0, 500);
  failures.push({
    suite: 'e2e',
    name,
    file: classname ?? 'e2e/tests',
    message,
    artifacts: [],
  });
}

console.log(JSON.stringify(failures));
