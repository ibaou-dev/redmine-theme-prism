import { test, expect } from '@playwright/test';
import playbook from '../playbook.json';
import * as fs from 'fs';
import * as path from 'path';

const BASE_URL = playbook.meta.base_url;
const screenshotDir = path.resolve(__dirname, '../../.screenshots/phase4-verification');

if (!fs.existsSync(screenshotDir)) {
    fs.mkdirSync(screenshotDir, { recursive: true });
}

test('Capture Phase 4 Screenshots', async ({ page }) => {
    // Login first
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

        // On the last project page, also capture hover states
        if (p.name === 'Overview') {
            const accountTrigger = page.locator('.em-account-trigger');
            if (await accountTrigger.isVisible()) {
                await accountTrigger.hover();
                await page.waitForTimeout(300);
                await page.screenshot({ path: path.join(screenshotDir, 'Account-Hover-Trigger.png') });

                // Hover over a link inside
                const myAccountLink = page.locator('.em-account-panel a.my-account');
                if (await myAccountLink.isVisible()) {
                    await myAccountLink.hover();
                    await page.waitForTimeout(300);
                    await page.screenshot({ path: path.join(screenshotDir, 'Account-Hover-Link.png') });
                }
            }
        }
    }
});
