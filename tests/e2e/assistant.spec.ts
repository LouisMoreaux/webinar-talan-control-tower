import { test, expect, openPage } from './fixtures';

test('agent chat opens and answers a read prompt', async ({ app }) => {
  test.setTimeout(150_000);
  await openPage(app, 1);
  await app.getByRole('button', { name: 'Assistant' }).click();
  const input = app.locator('textarea.a-ChatInput-text');
  await expect(input).toBeVisible();

  await input.fill('How many shipments are delayed?');
  await input.press('Enter');

  // greeting, our question, then the assistant's reply
  const messages = app.locator('.a-ChatItem-message');
  await expect(messages).toHaveCount(3, { timeout: 30_000 });
  // "Processing" shows first; the answer to a count question contains a number (outcome, not wording)
  await expect(messages.last()).toHaveText(/\d/, { timeout: 100_000 });
});
