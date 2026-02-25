import { test, expect } from '@playwright/test';
import playbook from '../playbook.json';

const BASE_URL = playbook.meta.base_url;

test('Debug Sidebar Toggle', async ({ page }) => {
    await page.goto(`${BASE_URL}/login`);
    await page.fill('input[name=username]', 'admin');
    await page.fill('input[name=password]', 'admin_redmine');
    await page.click('input[name=login]');

    await page.goto(`${BASE_URL}/projects/theme-dev/issues`);
    await page.waitForLoadState('networkidle');

    const info = await page.evaluate(() => {
        const el = document.getElementById('sidebar-switch-panel');
        if (!el) return 'Element not found';
        const style = window.getComputedStyle(el);
        return {
            tagName: el.tagName,
            id: el.id,
            display: style.display,
            visibility: style.visibility,
            opacity: style.opacity,
            position: style.position,
            top: style.top,
            right: style.right,
            width: style.width,
            height: style.height,
            parent: el.parentElement?.id || 'none'
        };
    });

    console.log('Sidebar Toggle Info:', JSON.stringify(info, null, 2));
});
