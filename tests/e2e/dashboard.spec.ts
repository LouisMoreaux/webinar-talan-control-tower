import { test, expect, openPage } from './fixtures';

test('dashboard loads with KPIs, charts and site cards', async ({ app }) => {
  await openPage(app, 1);
  await expect(app.getByRole('heading', { name: 'Total shipments' })).toBeVisible();
  await expect(app.getByRole('heading', { name: 'Value in transit' })).toBeVisible();
  await expect(app.getByRole('region', { name: 'Shipments by status' })).toBeVisible();
  await expect(app.getByRole('region', { name: 'Value by ETA week' })).toBeVisible();
  await expect(app.locator('.a-CardView-item').first()).toBeVisible();
  expect(await app.locator('.a-CardView-item').count()).toBeGreaterThan(1);
});

test('clicking a donut slice filters the site cards, Reset restores them', async ({ app }) => {
  await openPage(app, 1);
  const cards = app.locator('.a-CardView-item');
  await expect(cards.first()).toBeVisible();
  const all = await cards.count();

  // slices are the arc-shaped SVG paths (the legend markers are plain squares)
  await app.getByRole('region', { name: 'Shipments by status' }).locator('svg path[d*="A"]').first().click();
  await expect.poll(() => cards.count()).toBeLessThan(all);
  expect(await cards.count()).toBeGreaterThan(0);

  await app.getByRole('button', { name: 'Reset filters' }).click();
  await expect.poll(() => cards.count()).toBe(all);
});
