import { test, expect } from '@playwright/test';
import playbook from '../playbook.json';
import * as fs from 'fs';
import * as path from 'path';

const BASE_URL = playbook.meta.base_url;
const screenshotDir = path.resolve(__dirname, '../../.screenshots/logged-out');

if (!fs.existsSync(screenshotDir)) {
    fs.mkdirSync(screenshotDir, { recursive: true });
}

test('Logged Out Header and Hover Styles', async ({ page }) => {
    // 1. Logged out state
    await page.goto(`${BASE_URL}/login`);
    await page.screenshot({ path: path.join(screenshotDir, 'login-page.png') });

    // 2. Log in to check full-width hover
    await page.fill('input[name=username]', 'admin');
    await page.fill('input[name=password]', 'admin_redmine');
    await page.click('input[name=login]');

    await page.goto(`${BASE_URL}/projects/theme-dev`);

    // Hover over the "+" (new-object) to trigger menu-children
    const newObject = page.locator('#new-object');
    await newObject.hover();
    await page.waitForTimeout(300);
    await page.screenshot({ path: path.join(screenshotDir, 'new-object-dropdown-hover.png') });

    // Hover over account to trigger dropdown
    const accountTrigger = page.locator('.em-account-trigger');
    await accountTrigger.hover();
    await page.waitForTimeout(300);
    await page.screenshot({ path: path.join(screenshotDir, 'account-dropdown-hover.png') });
});
