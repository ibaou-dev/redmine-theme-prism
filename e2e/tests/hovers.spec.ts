import { test, expect } from '@playwright/test';
import playbook from '../playbook.json';
import * as fs from 'fs';
import * as path from 'path';

const BASE_URL = playbook.meta.base_url;
const screenshotDir = path.resolve(__dirname, '../../.screenshots/hovers');

if (!fs.existsSync(screenshotDir)) {
    fs.mkdirSync(screenshotDir, { recursive: true });
}

test('Hover Styles Verification', async ({ page }) => {
    await page.goto(`${BASE_URL}/login`);
    await page.fill('input[name=username]', 'admin');
    await page.fill('input[name=password]', 'admin_redmine');
    await page.click('input[name=login]');

    await page.goto(`${BASE_URL}/projects/theme-dev`);

    // 1. Menu Children Hover
    const newObject = page.locator('#new-object');
    await newObject.click(); // Click might be more stable to keep it open
    await page.waitForTimeout(500);
    // Hover over the first item in the dropdown
    await page.hover('.menu-children li:first-child a');
    await page.screenshot({ path: path.join(screenshotDir, 'menu-children-hover.png') });

    // 2. Account Dropdown Hover
    const accountTrigger = page.locator('.em-account-trigger');
    await accountTrigger.click();
    await page.waitForTimeout(500);
    // Hover over "My account"
    await page.hover('.em-account-panel a.my-account');
    await page.screenshot({ path: path.join(screenshotDir, 'account-dropdown-hover.png') });

    // 3. Project Jump Hover
    const projectJump = page.locator('#project-jump .drdn-trigger');
    await projectJump.click();
    await page.waitForTimeout(500);
    await page.hover('.drdn-items.projects a:first-child');
    await page.screenshot({ path: path.join(screenshotDir, 'project-jump-hover.png') });
});
