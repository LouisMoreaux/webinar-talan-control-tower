import { defineConfig } from '@playwright/test';

// Needs CT_URL (the application URL), CT_USER and CT_PASSWORD (a manager) in the environment.
for (const name of ['CT_URL', 'CT_USER', 'CT_PASSWORD']) {
  if (!process.env[name]) throw new Error(`${name} is not set`);
}

export default defineConfig({
  testDir: '.',
  testMatch: '*.spec.ts',
  fullyParallel: false,
  workers: 1,
  timeout: 60_000,
  expect: { timeout: 15_000 },
  reporter: [['list']],
  use: { trace: 'retain-on-failure', screenshot: 'only-on-failure' },
});
