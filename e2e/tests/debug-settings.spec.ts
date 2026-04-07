import { test } from '@playwright/test';

test('debug settings page', async ({ page }) => {
  test.setTimeout(30000);
  await page.goto('http://localhost:4010/login');
  await page.waitForSelector('#username');
  await page.fill('#username', 'admin');
  await page.fill('#password', 'admin');
  await page.click('input[type=submit]');
  await page.waitForNavigation({ timeout: 10000 }).catch(() => {});

  await page.goto('http://localhost:4010/settings/plugin/redmine_prism');
  await page.waitForLoadState('networkidle');
  
  const tabs = await page.locator('a.prism-tab').count();
  const url = page.url();
  const title = await page.title();
  console.log('URL:', url);
  console.log('Title:', title);
  console.log('Prism tabs found:', tabs);
  
  const tabAttrs = await page.locator('a.prism-tab').evaluateAll(els => 
    els.map(e => ({ text: e.textContent, tab: e.dataset.tab }))
  );
  console.log('Tab details:', JSON.stringify(tabAttrs));
});
