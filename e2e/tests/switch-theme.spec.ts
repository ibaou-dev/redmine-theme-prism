import { test, expect } from '@playwright/test';
import playbook from '../playbook.json';

const BASE_URL = playbook.meta.base_url;
const THEME_NAME = process.env.THEME_TO_SET || 'eurodyn-modern';

test('Switch Redmine Theme', async ({ page }) => {
  // Login
  await page.goto(`${BASE_URL}/login`);
  await page.fill('input[name=username]', 'admin');
  await page.fill('input[name=password]', 'admin_redmine');
  await page.click('input[name=login]');
  await expect(page.locator('#loggedas')).toContainText('admin');

  // Go to Settings -> Display
  await page.goto(`${BASE_URL}/settings?tab=display`);
  
  // Select Theme
  const themeSelect = page.locator('select#settings_ui_theme');
  await expect(themeSelect).toBeVisible();
  
  const options = await themeSelect.locator('option').evaluateAll(options => options.map(opt => (opt as HTMLOptionElement).value));
  console.log('Available theme values:', options);
  
  // Select by value
  await themeSelect.selectOption({ value: THEME_NAME });
  
  // Save - Click the save button in the display tab
  const saveButton = page.locator('#tab-content-display input[type=submit]');
  await saveButton.scrollIntoViewIfNeeded();
  await saveButton.click();
  
  // Verify
  await expect(page.locator('#flash_notice')).toContainText('Successful update');
  
  // Verify the selection persisted
  await expect(themeSelect).toHaveValue(THEME_NAME);
  
  console.log(`Theme switched to: ${THEME_NAME}`);
});
