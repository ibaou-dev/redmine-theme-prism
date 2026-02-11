import { test, expect } from '@playwright/test';
import playbook from '../playbook.json';

const BASE_URL = playbook.meta.base_url;
const THEME_NAME = process.env.THEME_TO_SET || 'Redjira'; // Case sensitive usually, but value is lowercase dir name usually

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
  
  const options = await themeSelect.locator('option').allInnerTexts();
  console.log('Available themes:', options);
  
  // Select by value (directory name)
  // We assume the directory name is 'redjira' (lowercase)
  await themeSelect.selectOption({ value: 'redjira' });
  
  // Save - Click the first visible save button
  await page.locator('input[name=commit]').first().click();
  
  // Verify
  await expect(page.locator('#flash_notice')).toContainText('Successful update');
  
  // Verify the selection persisted
  await expect(themeSelect).toHaveValue('redjira');
  
  console.log(`Theme switched to: redjira`);
});
