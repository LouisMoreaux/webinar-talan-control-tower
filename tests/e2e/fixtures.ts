import { test as base, expect, type Page } from '@playwright/test';

// Each test signs in itself: the APEX session cookie is bound to the session id in the URL,
// so a saved storage state cannot be reused.
async function signIn(page: Page) {
  await page.goto(process.env.CT_URL!);
  await page.locator('#P9999_USERNAME').fill(process.env.CT_USER!);
  await page.locator('#P9999_PASSWORD').fill(process.env.CT_PASSWORD!);
  await page.locator('button.t-Button--hot').click();
  await page.waitForFunction(() => !document.querySelector('#P9999_PASSWORD'));
}

/** Opens page <n> of the signed-in app, in the current APEX session. */
export async function openPage(page: Page, n: number) {
  const current = new URL(page.url());
  const session = current.searchParams.get('session');
  const appPath = current.pathname.replace(/\/[^/]*$/, ''); // drop the current page alias or number
  await page.goto(`${current.origin}${appPath}/${n}?session=${session}`);
}

export const test = base.extend<{ app: Page }>({
  app: async ({ page }, use) => {
    await signIn(page);
    await use(page);
  },
});
export { expect };
