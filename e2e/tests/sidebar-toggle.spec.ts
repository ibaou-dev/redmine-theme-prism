import { test, expect } from '@playwright/test';
import playbook from '../playbook.json';
import * as fs from 'fs';
import * as path from 'path';

const BASE_URL = playbook.meta.base_url;
const screenshotDir = path.resolve(__dirname, '../../.screenshots/sidebar-toggle');

if (!fs.existsSync(screenshotDir)) {
    fs.mkdirSync(screenshotDir, { recursive: true });
}

test('Sidebar Toggle States', async ({ page }) => {
    await page.goto(`${BASE_URL}/login`);
    await page.fill('input[name=username]', 'admin');
    await page.fill('input[name=password]', 'admin_redmine');
    await page.click('input[name=login]');

    // Navigate to a page with a sidebar (Issues List)
    await page.goto(`${BASE_URL}/projects/theme-dev/issues`);
    await page.waitForLoadState('networkidle');

    const toggle = page.locator('#sidebar-switch-button');
    const sidebar = page.locator('#sidebar');

    // 1. Expanded (Default)
    await page.screenshot({ path: path.join(screenshotDir, 'expanded.png') });

    // 2. Expanded - Mouse Over
    await toggle.hover();
    await page.screenshot({ path: path.join(screenshotDir, 'expanded-hover.png') });

    // 3. Click to close (Collapsed)
    await toggle.click();
    // Wait for transition if any, though Redmine toggle is usually fast
    await page.waitForTimeout(500);
    await page.screenshot({ path: path.join(screenshotDir, 'collapsed.png') });

    // 4. Collapsed - Mouse Over
    // In collapsed state, the toggle might move or change
    await toggle.hover();
    await page.screenshot({ path: path.join(screenshotDir, 'collapsed-hover.png') });
});
