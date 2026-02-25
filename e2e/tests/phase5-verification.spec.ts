import { test, expect } from '@playwright/test';
import playbook from '../playbook.json';
import * as fs from 'fs';
import * as path from 'path';

const BASE_URL = playbook.meta.base_url;
const screenshotDir = path.resolve(__dirname, '../../.screenshots/phase5-verification');

if (!fs.existsSync(screenshotDir)) {
    fs.mkdirSync(screenshotDir, { recursive: true });
}

test('Phase 5 Final Verification', async ({ page }) => {
    await page.goto(`${BASE_URL}/login`);
    await page.fill('input[name=username]', 'admin');
    await page.fill('input[name=password]', 'admin_redmine');
    await page.click('input[name=login]');

    const pages = [
        { name: 'Home', url: '/' },
        { name: 'MyPage', url: '/my/page' },
        { name: 'Issues', url: '/projects/theme-dev/issues' },
        { name: 'Activity', url: '/projects/theme-dev/activity' },
        { name: 'Overview', url: '/projects/theme-dev' },
    ];

    for (const p of pages) {
        await page.goto(`${BASE_URL}${p.url}`);
        await page.waitForLoadState('networkidle');
        await page.screenshot({ path: path.join(screenshotDir, `${p.name}.png`) });

        if (p.name === 'Overview') {
            // 1. Account Hover Trigger
            const accountTrigger = page.locator('.em-account-trigger');
            if (await accountTrigger.isVisible()) {
                await accountTrigger.hover();
                await page.waitForTimeout(500);
                await page.screenshot({ path: path.join(screenshotDir, 'Account-Hover-Trigger.png') });

                // 2. Account Hover Link
                const link = page.locator('.em-account-panel a.my-account');
                if (await link.isVisible()) {
                    await link.hover();
                    await page.waitForTimeout(500);
                    await page.screenshot({ path: path.join(screenshotDir, 'Account-Hover-Link.png') });
                }
            }

            // 3. Sidebar Toggle
            const toggle = page.locator('#sidebar-switch-panel');
            if (await toggle.isVisible()) {
                await page.screenshot({ path: path.join(screenshotDir, 'Sidebar-Toggle-Expanded.png') });
                await toggle.hover();
                await page.waitForTimeout(300);
                await page.screenshot({ path: path.join(screenshotDir, 'Sidebar-Toggle-Hover.png') });
            }
        }
    }
});
