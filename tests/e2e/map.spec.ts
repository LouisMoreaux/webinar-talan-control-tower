import { test, expect, openPage } from './fixtures';

test('Live Shipments map shows site markers and shipment routes', async ({ app }) => {
  await openPage(app, 4);
  await expect(app.locator('canvas.maplibregl-canvas')).toBeVisible();
  await app.waitForFunction(() => {
    const m = (window as any).apex?.region('live-map')?.getMapObject?.();
    return m && m.loaded() && Object.keys(m.getStyle().sources).length > 1;
  });

  // APEX adds one "<layer id>-source" per layer. Count features by geometry type.
  const counts = await app.evaluate(async () => {
    const m = (window as any).apex.region('live-map').getMapObject();
    const out = { lines: 0, points: 0 };
    for (const id of Object.keys(m.getStyle().sources).filter((s) => s.endsWith('-source'))) {
      const src = m.getSource(id);
      const data = typeof src.serialize === 'function' ? src.serialize().data : null;
      const feats = data && typeof data === 'object' ? data.features || [] : m.querySourceFeatures(id);
      for (const f of feats) {
        if (/LineString/.test(f.geometry.type)) out.lines++;
        else if (/Point/.test(f.geometry.type)) out.points++;
      }
    }
    return out;
  });
  expect(counts.points).toBeGreaterThan(0);
  expect(counts.lines).toBeGreaterThan(0);

  await expect(app.locator('.a-MapRegion-legendLabel', { hasText: 'Routes On time' })).toBeVisible();
  await expect(app.locator('.a-MapRegion-legendLabel', { hasText: 'Site critical' })).toBeVisible();
});
