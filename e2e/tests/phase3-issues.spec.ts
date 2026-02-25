import { test, expect } from '@playwright/test';
import playbook from '../playbook.json';
import * as fs from 'fs';
import * as path from 'path';

const BASE_URL = playbook.meta.base_url;
const screenshotDir = path.resolve(__dirname, '../../.screenshots/phase3-issues');

if (!fs.existsSync(screenshotDir)) {
    fs.mkdirSync(screenshotDir, { recursive: true });
}

test('Document Phase 3 Issues', async ({ page }) => {
    await page.goto(`${BASE_URL}/login`);
    await page.fill('input[name=username]', 'admin');
    await page.fill('input[name=password]', 'admin_redmine');
    await page.click('input[name=login]');

    await page.goto(`${BASE_URL}/projects/theme-dev/issues`);
    await page.waitForLoadState('networkidle');

    // 1. Top menu and Header overview
    await page.screenshot({ path: path.join(screenshotDir, 'header-overview-before.png') });

    // 2. Search Expansion Animation Issue
    const searchInput = page.locator('#q');
    await searchInput.focus();
    await page.waitForTimeout(500); // wait for animation
    await page.screenshot({ path: path.join(screenshotDir, 'search-expanded-before.png') });

    // 3. Sidebar toggle area (zoom in or check visibility)
    const sidebarToggleArea = page.locator('#main'); // main contains the relative panel
    await page.screenshot({ path: path.join(screenshotDir, 'sidebar-area-before.png') });
});
