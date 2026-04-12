/**
 * PRISM Visual Audit — screenshots at desktop / tablet / mobile
 * across key pages, in light + dark mode.
 * Includes interactive state captures: search open, project-jump open,
 * account dropdown open, sidebar collapsed, mobile menu states, overlaps.
 *
 * Run:  npx playwright test visual-audit --workers=1
 * Out:  .screenshots/visual-audit/{viewport}/{slug}.png
 */

import { test, Page, BrowserContext } from '@playwright/test';
import * as fs from 'fs';
import * as path from 'path';

const BASE_URL  = 'http://localhost:4010';
const ADMIN     = { user: 'admin', pass: 'admin_redmine' };
const SHOTS_DIR = path.resolve(__dirname, '../../.screenshots/visual-audit');

const VIEWPORTS = [
  { name: 'desktop', width: 1280, height: 900 },
  { name: 'tablet',  width: 768,  height: 1024 },
  { name: 'mobile',  width: 375,  height: 812 },
];

// ─── helpers ─────────────────────────────────────────────────

function shot(vp: string, slug: string) {
  const dir = path.join(SHOTS_DIR, vp);
  fs.mkdirSync(dir, { recursive: true });
  return path.join(dir, `${slug}.png`);
}

async function login(page: Page) {
  await page.goto(`${BASE_URL}/login`);
  await page.locator('input[name=username]').fill('');
  await page.locator('input[name=username]').type(ADMIN.user);
  await page.locator('input[name=password]').fill('');
  await page.locator('input[name=password]').type(ADMIN.pass);
  await page.locator('input[name=login]').click();
  await page.waitForURL(`${BASE_URL}/my/page`, { timeout: 15000 });
}

async function setTheme(page: Page, themeId: string) {
  await page.request.put(`${BASE_URL}/settings`, {
    form: { 'settings[ui_theme]': themeId, authenticity_token: '' },
  }).catch(() => null);

  await page.goto(`${BASE_URL}/settings?tab=display`);
  const sel = page.locator('select#settings_ui_theme');
  await sel.waitFor({ state: 'visible', timeout: 8000 });
  const options = await sel.locator('option').allTextContents();
  const label = options.find(o => o.toLowerCase().includes(themeId));
  if (label) {
    await sel.selectOption({ label });
    await page.evaluate(() => {
      const btn = document.querySelector<HTMLInputElement>('input[type=submit]');
      if (btn) btn.click();
    });
    await page.waitForTimeout(1500);
  }
}

async function capture(page: Page, vp: string, slug: string, opts?: { fullPage?: boolean }) {
  await page.waitForLoadState('networkidle');
  await page.screenshot({ path: shot(vp, slug), fullPage: opts?.fullPage ?? true });
}

async function setDarkMode(page: Page, on: boolean) {
  const key = on ? 'dark' : 'auto';
  await page.evaluate((k) => localStorage.setItem('prism-theme', k), key);
  await page.reload({ waitUntil: 'networkidle' });
}

// ─── interactive state helpers ────────────────────────────────

/** Capture the search widget in its focused/active state */
async function captureSearchActive(page: Page, vp: string, slug: string) {
  const searchInput = page.locator('#q');
  if (await searchInput.count() === 0) return;
  // Skip if hidden (responsive breakpoints may hide it)
  const isVisible = await searchInput.evaluate((el) => {
    const cs = window.getComputedStyle(el);
    return cs.display !== 'none' && cs.visibility !== 'hidden';
  }).catch(() => false);
  if (!isVisible) return;
  await searchInput.click();
  await page.waitForTimeout(300);
  await page.screenshot({ path: shot(vp, slug), fullPage: false });
  await page.keyboard.press('Escape');
}

/** Capture the project-jump dropdown open */
async function captureProjectJump(page: Page, vp: string, slug: string) {
  const jumpInput = page.locator('#project-jump input, #project-jump select').first();
  if (await jumpInput.count() === 0) return;
  // Skip if hidden
  const isVisible = await jumpInput.evaluate((el) => {
    const cs = window.getComputedStyle(el);
    return cs.display !== 'none' && cs.visibility !== 'hidden';
  }).catch(() => false);
  if (!isVisible) return;
  await jumpInput.click();
  await page.waitForTimeout(400);
  await page.screenshot({ path: shot(vp, slug), fullPage: false });
  await page.keyboard.press('Escape');
  await page.waitForTimeout(200);
}

/** Capture the account dropdown open */
async function captureAccountDropdown(page: Page, vp: string, slug: string) {
  const trigger = page.locator('.prism-account-trigger');
  if (!(await trigger.isVisible())) return;
  await trigger.hover();
  await page.waitForTimeout(350);
  await page.screenshot({ path: shot(vp, slug), fullPage: false });
  // Click elsewhere to close
  await page.mouse.click(10, 10);
  await page.waitForTimeout(200);
}

/** Open mobile flyout and capture */
async function captureMobileFlyout(page: Page, vp: string, slug: string) {
  const toggle = page.locator('.mobile-toggle-button, #toggle-mobile-menu, a[onclick*="toggle"]').first();
  if (await toggle.count() === 0) return;
  await toggle.click({ force: true });
  await page.waitForTimeout(600);
  await page.screenshot({ path: shot(vp, slug), fullPage: false });
  // Navigate away to close
  await page.goto(`${BASE_URL}/my/page`);
  await page.waitForLoadState('networkidle');
}

/** Check for z-index / overlap issues by injecting a highlight overlay */
async function captureOverlapAudit(page: Page, vp: string, slug: string) {
  // Highlight all fixed/absolute/sticky elements in red outline
  await page.evaluate(() => {
    document.querySelectorAll('*').forEach((el) => {
      const cs = window.getComputedStyle(el);
      const pos = cs.position;
      if (pos === 'fixed' || pos === 'sticky') {
        (el as HTMLElement).style.outline = '2px solid red';
        (el as HTMLElement).style.outlineOffset = '-2px';
      }
    });
  });
  await page.screenshot({ path: shot(vp, slug), fullPage: false });
  // Reload to remove highlights
  await page.reload({ waitUntil: 'networkidle' });
}

// ─── per-viewport capture flow ───────────────────────────────

async function captureAll(ctx: BrowserContext, vp: string, w: number, h: number) {
  const page = await ctx.newPage();
  await page.setViewportSize({ width: w, height: h });
  const isMobile = w < 600;
  const isTablet = w >= 600 && w < 1024;

  // 01 — Login page (logged out)
  await page.goto(`${BASE_URL}/login`);
  await capture(page, vp, '01-login');

  // ── Log in ──
  await page.locator('input[name=username]').fill(ADMIN.user);
  await page.locator('input[name=password]').fill(ADMIN.pass);
  await page.locator('input[name=login]').click();
  await page.waitForURL(`${BASE_URL}/my/page`, { timeout: 15000 });

  // 02 — My Page (light)
  await capture(page, vp, '02-home-light');

  // 02b — Header close-up (full-width, viewport height only)
  await page.screenshot({ path: shot(vp, '02b-header-closeup'), fullPage: false });

  // 03 — My Page (dark)
  await setDarkMode(page, true);
  await capture(page, vp, '03-home-dark');
  await setDarkMode(page, false);

  // 04 — Projects index
  await page.goto(`${BASE_URL}/projects`);
  await capture(page, vp, '04-projects');

  // 05 — Issues list (global)
  await page.goto(`${BASE_URL}/issues`);
  await capture(page, vp, '05-issues-list');

  // 06 — Issues list (dark)
  await setDarkMode(page, true);
  await capture(page, vp, '06-issues-dark');
  await setDarkMode(page, false);

  // 07 — Admin / settings display tab (desktop + tablet)
  if (!isMobile) {
    await page.goto(`${BASE_URL}/settings?tab=display`);
    await capture(page, vp, '07-admin-settings');
  }

  // ── Interactive state captures ──

  // 08a — Account dropdown open
  await page.goto(`${BASE_URL}/my/page`);
  await page.waitForLoadState('networkidle');
  if (!isMobile) {
    await captureAccountDropdown(page, vp, '08a-account-dropdown');
  }

  // 08b — Search widget active (focused)
  await page.goto(`${BASE_URL}/my/page`);
  await page.waitForLoadState('networkidle');
  await captureSearchActive(page, vp, '08b-search-active');

  // 08c — Project jump dropdown open
  await page.goto(`${BASE_URL}/my/page`);
  await page.waitForLoadState('networkidle');
  await captureProjectJump(page, vp, '08c-project-jump-open');

  // 08d — Overlap audit (highlights fixed/sticky elements)
  await page.goto(`${BASE_URL}/issues`);
  await page.waitForLoadState('networkidle');
  await captureOverlapAudit(page, vp, '08d-overlap-audit');

  // ── Mobile-specific ──
  if (isMobile || isTablet) {
    // 09a — Flyout menu open
    await page.goto(`${BASE_URL}/my/page`);
    await page.waitForLoadState('networkidle');
    await captureMobileFlyout(page, vp, '09a-flyout-open');

    // 09b — Flyout menu open in dark mode
    await page.goto(`${BASE_URL}/my/page`);
    await setDarkMode(page, true);
    await captureMobileFlyout(page, vp, '09b-flyout-dark');
    await setDarkMode(page, false);

    // 09c — Search widget tap (mobile — check if it overlaps header)
    await page.goto(`${BASE_URL}/my/page`);
    await page.waitForLoadState('networkidle');
    await captureSearchActive(page, vp, '09c-mobile-search');
  }

  // ── Project pages ──
  await page.goto(`${BASE_URL}/projects`);
  await page.waitForLoadState('networkidle');
  const projectLink = page.locator('ul.projects a.project').first();
  if (await projectLink.count() > 0) {
    const href = await projectLink.getAttribute('href') || '';

    await page.goto(`${BASE_URL}${href}`);
    await capture(page, vp, '10-project-overview');

    await page.goto(`${BASE_URL}${href}/issues`);
    await capture(page, vp, '11-project-issues');

    // 11b — Sidebar collapse toggle (desktop/tablet)
    if (!isMobile) {
      const switchBtn = page.locator('#sidebar-switch-button');
      if (await switchBtn.isVisible()) {
        // Hover state
        await switchBtn.hover();
        await page.waitForTimeout(200);
        await page.screenshot({ path: shot(vp, '11b-sidebar-toggle-hover'), fullPage: false });
        // Collapsed state
        await switchBtn.click({ force: true });
        await page.waitForTimeout(400);
        await capture(page, vp, '11c-sidebar-collapsed');
        await switchBtn.click({ force: true });
        await page.waitForTimeout(400);
      }
    }

    // Dark mode on project issues
    await setDarkMode(page, true);
    await page.goto(`${BASE_URL}${href}/issues`);
    await capture(page, vp, '12-project-issues-dark');
    await setDarkMode(page, false);

    // Wiki
    await page.goto(`${BASE_URL}${href}/wiki`).catch(() => null);
    await capture(page, vp, '13-wiki');
  }

  // 14 — New issue form
  await page.goto(`${BASE_URL}/issues/new`).catch(() => null);
  await capture(page, vp, '14-new-issue-form');

  // 14b — New issue form dark
  await setDarkMode(page, true);
  await page.goto(`${BASE_URL}/issues/new`).catch(() => null);
  await capture(page, vp, '14b-new-issue-form-dark');
  await setDarkMode(page, false);

  await page.close();
}

// ─── Tests ───────────────────────────────────────────────────

test.describe('Prism Visual Audit', () => {
  test.setTimeout(420000); // 7 min — interactive captures add time

  test('0. Activate Prism theme', async ({ browser }) => {
    const ctx = await browser.newContext({ viewport: { width: 1280, height: 900 } });
    const page = await ctx.newPage();
    await login(page);
    await setTheme(page, 'prism');
    await page.close();
    await ctx.close();
  });

  for (const vp of VIEWPORTS) {
    test(`1. Capture ${vp.name} (${vp.width}×${vp.height})`, async ({ browser }) => {
      const ctx = await browser.newContext({ viewport: { width: vp.width, height: vp.height } });
      await captureAll(ctx, vp.name, vp.width, vp.height);
      await ctx.close();
    });
  }
});
