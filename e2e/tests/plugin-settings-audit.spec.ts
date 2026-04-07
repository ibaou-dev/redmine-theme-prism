import { test } from '@playwright/test';
import * as path from 'path';
import * as fs from 'fs';

const SCREENSHOTS = '/home/ibaou/workspace/redmine-theme-prism/.screenshots/plugin-settings';

test('Plugin settings page screenshots', async ({ page }) => {
  test.setTimeout(60000);
  fs.mkdirSync(SCREENSHOTS, { recursive: true });

  // Login
  await page.goto('http://localhost:4010/login');
  await page.waitForSelector('#username');
  await page.locator('#username').fill('');
  await page.locator('#username').type('admin');
  await page.locator('#password').fill('');
  await page.locator('#password').type('admin_redmine');
  await page.click('input[type=submit]');
  await page.waitForNavigation({ timeout: 15000 }).catch(() => {});
  await page.waitForTimeout(500);

  // Settings page - branding tab
  await page.goto('http://localhost:4010/settings/plugin/redmine_prism');
  await page.waitForLoadState('networkidle');
  await page.screenshot({ path: path.join(SCREENSHOTS, '01-branding-tab.png') });

  // Typography tab
  await page.locator('a.prism-tab[data-tab="typography"]').click();
  await page.waitForTimeout(300);
  await page.screenshot({ path: path.join(SCREENSHOTS, '02-typography-tab.png') });

  // Dynamic colors tab
  await page.locator('a.prism-tab[data-tab="dynamic-colors"]').click();
  await page.waitForTimeout(300);
  await page.screenshot({ path: path.join(SCREENSHOTS, '03-dynamic-colors-tab.png') });

  // Advanced tab
  await page.locator('a.prism-tab[data-tab="advanced"]').click();
  await page.waitForTimeout(300);
  await page.screenshot({ path: path.join(SCREENSHOTS, '04-advanced-tab.png') });

  // My account — per-user prefs
  await page.goto('http://localhost:4010/my/account');
  await page.waitForLoadState('networkidle');
  await page.screenshot({ path: path.join(SCREENSHOTS, '05-my-account-prism-prefs.png') });
});
// Extra: full-page my account
test('My account full page', async ({ page }) => {
  test.setTimeout(30000);
  await page.goto('http://localhost:4010/login');
  await page.waitForSelector('#username');
  await page.locator('#username').fill('');
  await page.locator('#username').type('admin');
  await page.locator('#password').fill('');
  await page.locator('#password').type('admin_redmine');
  await page.click('input[type=submit]');
  await page.waitForNavigation({ timeout: 10000 }).catch(() => {});

  await page.goto('http://localhost:4010/my/account');
  await page.waitForLoadState('networkidle');
  
  const prismSection = await page.locator('fieldset.prism-user-prefs').count();
  console.log('Prism section count:', prismSection);
  
  await page.screenshot({ 
    path: '/home/ibaou/workspace/redmine-theme-prism/.screenshots/plugin-settings/05b-my-account-fullpage.png',
    fullPage: true 
  });
});
