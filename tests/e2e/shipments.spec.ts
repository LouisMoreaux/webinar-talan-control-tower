import { test, expect, openPage } from './fixtures';

// Tests tag their data with this carrier; tests/e2e/cleanup.sql removes it.
const CARRIER = 'E2E-TEST';

function etaInDays(days: number) {
  const d = new Date(Date.now() + days * 86_400_000);
  const p = (n: number) => String(n).padStart(2, '0');
  return `${p(d.getMonth() + 1)}/${p(d.getDate())}/${d.getFullYear()}`; // the date picker's DS format (en-US)
}

test('shipment form shows validation errors', async ({ app }) => {
  await openPage(app, 3);

  // nothing entered: required items are flagged
  await app.getByRole('button', { name: 'Create shipment' }).click();
  await expect(app.locator('.t-Form-error, .a-Notification--error, #t_Alert_Notification').first()).toBeVisible();
  await expect(app.locator('#P3_VALUE')).toBeVisible(); // still on the form

  // same origin and destination, value 0
  const origin = app.locator('#P3_ORIGIN');
  const name = (await origin.locator('option').allInnerTexts()).find((t) => t.trim() && !/select/i.test(t))!;
  await origin.selectOption({ label: name });
  await app.locator('#P3_DESTINATION').selectOption({ label: name });
  await app.locator('#P3_VALUE').fill('0');
  await app.locator('#P3_ETA_input').fill(etaInDays(30));
  await app.locator('#P3_CARRIER').fill(CARRIER);
  await app.getByRole('button', { name: 'Create shipment' }).click();
  await expect(app.getByText('Origin and destination must be different sites.').first()).toBeVisible();
  await expect(app.getByText('Enter a shipment value greater than zero.').first()).toBeVisible();
});

test('a new shipment appears in the shipment list', async ({ app }) => {
  await openPage(app, 3);
  const options = (await app.locator('#P3_ORIGIN option').allInnerTexts()).map((t) => t.trim()).filter((t) => t && !/select/i.test(t));
  await app.locator('#P3_ORIGIN').selectOption({ label: options[0] });
  await app.locator('#P3_DESTINATION').selectOption({ label: options[1] });
  await app.locator('#P3_VALUE').fill('1234');
  await app.locator('#P3_ETA_input').fill(etaInDays(30));
  await app.locator('#P3_CARRIER').fill(CARRIER);
  await app.getByRole('button', { name: 'Create shipment' }).click();

  // the app returns to the Shipments page with the new row in the report
  await expect(app.getByText(/Shipment SHP-\d+ created\./)).toBeVisible();
  const reference = (await app.getByText(/Shipment SHP-\d+ created\./).innerText()).match(/SHP-\d+/)![0];
  await expect(app.getByRole('row').filter({ hasText: reference }).filter({ hasText: CARRIER })).toHaveCount(1);
});
