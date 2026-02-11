import { test, expect } from '@playwright/test';
import playbook from '../playbook.json';
import * as fs from 'fs';
import * as path from 'path';

const BASE_URL = playbook.meta.base_url;

const screenshotBaseDir = path.resolve(__dirname, '../../.screenshots', process.env.THEME_NAME || 'default');
if (!fs.existsSync(screenshotBaseDir)) {
  fs.mkdirSync(screenshotBaseDir, { recursive: true });
}

test.describe('Redmine UI Crawler', () => {

  test.beforeEach(async ({ page }) => {
    await page.goto(`${BASE_URL}/login`);
    await page.fill('input[name=username]', 'admin');
    await page.fill('input[name=password]', 'admin_redmine');
    await page.click('input[name=login]');
    await expect(page.locator('#loggedas')).toContainText('admin');
  });

  for (const category of playbook.categories) {
    for (const scenario of category.scenarios) {
      test(`${category.name} - ${scenario.name}`, async ({ page }) => {
        const fullPath = `${category.path}${scenario.path}`;
        console.log(`Navigating to: ${fullPath}`);
        
        await page.goto(`${BASE_URL}${fullPath}`);
        await page.waitForLoadState('networkidle');

        // Handle Interactions
        if (scenario.interactions) {
          for (const action of scenario.interactions) {
            console.log(`Executing interaction: ${action.type} on ${action.selector || ''}`);
            if (action.type === 'click' && action.selector) {
               await page.click(action.selector);
            } else if (action.type === 'hover' && action.selector) {
               await page.hover(action.selector);
            } else if (action.type === 'wait' && action.ms) {
               await page.waitForTimeout(action.ms);
            } else if (action.type === 'fill' && action.selector) {
               await page.fill(action.selector, action.value);
            } else if (action.type === 'select' && action.selector) {
               await page.selectOption(action.selector, action.value);
            } else if (action.type === 'check' && action.selector) {
               await page.check(action.selector);
            }
          }
        }

        const categoryDir = path.join(screenshotBaseDir, category.name.replace(/\s+/g, '_'));
        if (!fs.existsSync(categoryDir)) {
          fs.mkdirSync(categoryDir, { recursive: true });
        }

        const filename = scenario.name.replace(/\s+/g, '_') + '.png';
        await page.screenshot({ path: path.join(categoryDir, filename), fullPage: true });
      });
    }
  }
});
