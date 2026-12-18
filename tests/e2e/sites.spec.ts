import { test, expect, openPage } from './fixtures';

const SITE = 'Port of Hamburg';
const DRAWER = 'iframe[title="Edit site"]';

test('Site drawer opens, validates and saves for a manager', async ({ app }) => {
  await openPage(app, 5);
  const edit = () => app.locator('.a-CardView-item', { hasText: SITE }).getByRole('link', { name: 'Edit' }).click();

  await edit();
  const drawer = app.frameLocator(DRAWER);
  await expect(drawer.getByLabel('Name')).toHaveValue(SITE);
  const original = await drawer.getByLabel('Latitude').inputValue();
  await drawer.getByRole('button', { name: 'Cancel' }).click();
  await expect(app.locator(DRAWER)).toHaveCount(0);

  const saveLatitude = async (value: string) => {
    await edit();
    await app.frameLocator(DRAWER).getByLabel('Latitude').fill(value);
    await app.frameLocator(DRAWER).getByRole('button', { name: 'Save' }).click();
  };

  try {
    // invalid latitude: the drawer stays open with an error and nothing is saved
    await edit();
    await drawer.getByLabel('Latitude').fill('999');
    await drawer.getByRole('button', { name: 'Save' }).click();
    await expect(drawer.getByText(/latitude/i).filter({ hasText: /between|range|-90/i }).first()).toBeVisible();
    await drawer.getByRole('button', { name: 'Cancel' }).click();
    await expect(app.locator('.a-CardView-item', { hasText: SITE })).not.toContainText('999');

    // valid change saves, closes the drawer and shows on the card
    const changed = (Number(original) + 0.001).toFixed(3);
    await saveLatitude(changed);
    await expect(app.locator(DRAWER)).toHaveCount(0);
    await expect(app.locator('.a-CardView-item', { hasText: SITE })).toContainText(changed);
  } finally {
    // put the site back as it was, even when an assertion above failed
    if (await app.locator(DRAWER).count()) {
      await app.frameLocator(DRAWER).getByRole('button', { name: 'Cancel' }).click();
      await expect(app.locator(DRAWER)).toHaveCount(0);
    }
    await saveLatitude(original);
    await expect(app.locator(DRAWER)).toHaveCount(0);
  }
});
