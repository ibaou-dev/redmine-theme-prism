/* ============================================================
   PRISM — Theme JavaScript
   Dark mode toggle, avatar dropdown & smooth UX enhancements
   Theme: prism | Companion plugin: redmine_prism
   Version: 0.1.0
   ============================================================ */

(function () {
    'use strict';

    // ─── Dark Mode: run immediately to avoid FOUC ───────────────
    // This block runs synchronously before DOMContentLoaded so the
    // correct data-theme is set before the browser first renders.

    var THEME_KEY = 'prism-theme'; // stored values: 'light' | 'dark' | 'auto'

    function getStoredTheme() {
        try { return localStorage.getItem(THEME_KEY) || 'auto'; }
        catch (e) { return 'auto'; }
    }

    function resolveTheme(mode) {
        if (mode === 'dark') return 'dark';
        if (mode === 'light') return 'light';
        // 'auto' — respect OS preference
        return (window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches)
            ? 'dark' : 'light';
    }

    function applyTheme(mode) {
        document.documentElement.setAttribute('data-theme', resolveTheme(mode));
    }

    // Apply immediately (before DOM is ready) to prevent flash of wrong theme
    applyTheme(getStoredTheme());

    // ─── Listen for OS-level color scheme changes (auto mode only) ───
    if (window.matchMedia) {
        window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', function () {
            if (getStoredTheme() === 'auto') {
                applyTheme('auto');
                updateToggleButton();
            }
        });
    }


    // ─── DOM-dependent enhancements ─────────────────────────────
    document.addEventListener('DOMContentLoaded', function () {

        // ── 1. Dark Mode Toggle Button ───────────────────────────
        initThemeToggle();

        // ── 2. Search Widget Refinement ─────────────────────────
        initSearchWidget();

        // ── 3. Header Layout Unification ────────────────────────
        initHeaderLayout();

        // ── 4. Avatar Hover Dropdown ────────────────────────────
        initAccountDropdown();

        // ── 5. Viewport detection ───────────────────────────────
        initViewportClasses();

    });


    // ─── Theme Toggle ────────────────────────────────────────────

    function themeLabel(mode) {
        if (mode === 'light') return 'Switch to dark mode';
        if (mode === 'dark')  return 'Switch to auto mode';
        return 'Switch to light mode';
    }

    function themeSvg(resolvedTheme) {
        if (resolvedTheme === 'dark') {
            // Moon icon
            return '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg>';
        }
        // Sun icon
        return '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="5"/><line x1="12" y1="1" x2="12" y2="3"/><line x1="12" y1="21" x2="12" y2="23"/><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"/><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"/><line x1="1" y1="12" x2="3" y2="12"/><line x1="21" y1="12" x2="23" y2="12"/><line x1="4.22" y1="19.78" x2="5.64" y2="18.36"/><line x1="18.36" y1="5.64" x2="19.78" y2="4.22"/></svg>';
    }

    var toggleBtn = null;

    function updateToggleButton() {
        if (!toggleBtn) return;
        var mode = getStoredTheme();
        var resolved = resolveTheme(mode);
        toggleBtn.innerHTML = themeSvg(resolved);
        toggleBtn.setAttribute('title', themeLabel(mode));
        toggleBtn.setAttribute('aria-label', themeLabel(mode));
        // Show a tiny badge when mode is 'auto' so user knows it's system-controlled
        toggleBtn.setAttribute('data-mode', mode);
    }

    function cycleTheme() {
        var current = getStoredTheme();
        var next = current === 'auto' ? 'light' : current === 'light' ? 'dark' : 'auto';
        try { localStorage.setItem(THEME_KEY, next); } catch (e) {}
        applyTheme(next);
        updateToggleButton();
    }

    function initThemeToggle() {
        var topMenu = document.getElementById('top-menu');
        if (!topMenu) return;

        toggleBtn = document.createElement('button');
        toggleBtn.className = 'prism-theme-toggle';
        toggleBtn.setAttribute('type', 'button');
        updateToggleButton();

        toggleBtn.addEventListener('click', cycleTheme);

        // Insert before the first child of top-menu (to appear on the left of account)
        var account = document.getElementById('account');
        if (account) {
            topMenu.insertBefore(toggleBtn, account);
        } else {
            topMenu.appendChild(toggleBtn);
        }

        // Also inject toggle into the mobile flyout menu (top-menu is hidden on mobile)
        initFlyoutThemeToggle();
    }

    function initFlyoutThemeToggle() {
        var flyout = document.querySelector('.flyout-menu, .js-flyout-menu');
        if (!flyout) return;

        var flyoutToggle = document.createElement('button');
        flyoutToggle.className = 'prism-theme-toggle prism-flyout-theme-toggle';
        flyoutToggle.setAttribute('type', 'button');

        var mode = getStoredTheme();
        var resolved = resolveTheme(mode);
        flyoutToggle.innerHTML = themeSvg(resolved);
        flyoutToggle.setAttribute('title', themeLabel(mode));
        flyoutToggle.setAttribute('aria-label', themeLabel(mode));
        flyoutToggle.setAttribute('data-mode', mode);

        flyoutToggle.addEventListener('click', function () {
            cycleTheme();
            // Sync the flyout button state
            var m = getStoredTheme();
            var r = resolveTheme(m);
            flyoutToggle.innerHTML = themeSvg(r);
            flyoutToggle.setAttribute('title', themeLabel(m));
            flyoutToggle.setAttribute('aria-label', themeLabel(m));
            flyoutToggle.setAttribute('data-mode', m);
        });

        // Insert after the avatar section (or at the top of flyout if no avatar)
        var avatar = flyout.querySelector('.flyout-menu__avatar');
        if (avatar && avatar.nextSibling) {
            flyout.insertBefore(flyoutToggle, avatar.nextSibling);
        } else if (avatar) {
            flyout.appendChild(flyoutToggle);
        } else {
            flyout.insertBefore(flyoutToggle, flyout.firstChild);
        }
    }


    // ─── Search Widget ───────────────────────────────────────────

    function initSearchWidget() {
        var quickSearch = document.getElementById('quick-search');
        if (!quickSearch) return;

        var searchInput = document.getElementById('q');
        if (!searchInput) return;

        searchInput.setAttribute('placeholder', 'Search...');

        var label = quickSearch.querySelector('label');
        if (label) label.style.display = 'none';

        Array.from(quickSearch.childNodes).forEach(function (node) {
            if (node.nodeType === 3 && node.textContent.includes('Search')) {
                node.textContent = '';
            }
        });

        var searchIcon = document.createElement('span');
        searchIcon.className = 'prism-search-icon';
        searchIcon.innerHTML = '<svg width="14" height="14" viewBox="0 0 14 14" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><circle cx="6" cy="6" r="4.5"/><path d="M10 10l3 3"/></svg>';
        searchInput.parentNode.insertBefore(searchIcon, searchInput);
    }


    // ─── Header Layout ───────────────────────────────────────────

    function initHeaderLayout() {
        var header = document.getElementById('header');
        if (!header) return;

        var title = header.querySelector('h1');
        var quickSearch = document.getElementById('quick-search');
        var projectJump = document.getElementById('project-jump');

        if (!title && !quickSearch && !projectJump) return;

        // Apply logo class if --prism-logo-url is set by the companion plugin
        if (title) {
            var logoUrl = getComputedStyle(document.documentElement)
                              .getPropertyValue('--prism-logo-url').trim();
            if (logoUrl && logoUrl !== 'none' && logoUrl.length > 5) {
                title.classList.add('has-logo');
            }
        }

        var headerTop = document.createElement('div');
        headerTop.className = 'prism-header-top';

        var headerWidgets = document.createElement('div');
        headerWidgets.className = 'prism-header-widgets';

        if (quickSearch) headerWidgets.appendChild(quickSearch);
        if (projectJump) headerWidgets.appendChild(projectJump);

        if (title) headerTop.appendChild(title);
        headerTop.appendChild(headerWidgets);

        header.insertBefore(headerTop, header.firstChild);
    }


    // ─── Account Avatar Dropdown ─────────────────────────────────

    function initAccountDropdown() {
        var account = document.getElementById('account');
        if (!account) return;

        var loginLink = account.querySelector('a.login');
        if (loginLink) {
            account.classList.add('prism-not-logged-in');
            return;
        }

        var accountLinks = account.querySelectorAll('li');
        if (accountLinks.length === 0) return;

        var loggedAs = document.getElementById('loggedas');
        var username = '';
        if (loggedAs) {
            var userLink = loggedAs.querySelector('a');
            if (userLink) username = userLink.textContent.trim();
        }

        var wrapper = document.createElement('div');
        wrapper.className = 'prism-account-dropdown';

        var trigger = document.createElement('button');
        trigger.className = 'prism-account-trigger';
        trigger.setAttribute('type', 'button');
        trigger.setAttribute('aria-expanded', 'false');
        trigger.setAttribute('aria-haspopup', 'true');

        var initials = username ? username.charAt(0).toUpperCase() : '?';
        trigger.innerHTML =
            '<span class="prism-avatar-circle">' + initials + '</span>' +
            '<span class="prism-account-name">' + (username || 'Account') + '</span>' +
            '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><path d="M6 9l6 6 6-6"/></svg>';

        var panel = document.createElement('div');
        panel.className = 'prism-account-panel';
        panel.setAttribute('role', 'menu');

        // Clone the original <ul> into our panel FIRST (before touching original)
        // Then mark the original so CSS can hide it — Redmine's flyout JS still
        // finds and clones it for the mobile PROFILE section.
        var ul = account.querySelector('ul');
        if (ul) {
            panel.appendChild(ul.cloneNode(true));
            // Mark original — hidden via CSS rule, not inline style (avoids clone inheritance)
            ul.setAttribute('data-prism-original', 'true');
        }

        wrapper.appendChild(trigger);
        wrapper.appendChild(panel);

        // Insert wrapper as first child — keep the original ul in DOM after it
        account.insertBefore(wrapper, account.firstChild);

        // Show/hide logic with delay
        var hideTimeout;

        function showPanel() {
            clearTimeout(hideTimeout);
            panel.classList.add('prism-visible');
            trigger.setAttribute('aria-expanded', 'true');
        }

        function hidePanel() {
            hideTimeout = setTimeout(function () {
                panel.classList.remove('prism-visible');
                trigger.setAttribute('aria-expanded', 'false');
            }, 200);
        }

        wrapper.addEventListener('mouseenter', showPanel);
        wrapper.addEventListener('mouseleave', hidePanel);

        trigger.addEventListener('click', function (e) {
            e.stopPropagation();
            if (panel.classList.contains('prism-visible')) {
                panel.classList.remove('prism-visible');
                trigger.setAttribute('aria-expanded', 'false');
            } else {
                showPanel();
            }
        });

        // Keyboard: Escape closes the panel
        trigger.addEventListener('keydown', function (e) {
            if (e.key === 'Escape') {
                panel.classList.remove('prism-visible');
                trigger.setAttribute('aria-expanded', 'false');
                trigger.focus();
            }
        });

        document.addEventListener('click', function (e) {
            if (!wrapper.contains(e.target)) {
                panel.classList.remove('prism-visible');
                trigger.setAttribute('aria-expanded', 'false');
            }
        });

        if (loggedAs) loggedAs.style.display = 'none';
    }


    // ─── Viewport Detection ──────────────────────────────────────

    function initViewportClasses() {
        function setViewportClass() {
            var w = window.innerWidth;
            var body = document.body;
            body.classList.remove('prism-mobile', 'prism-tablet', 'prism-desktop');
            if (w <= 480) {
                body.classList.add('prism-mobile');
            } else if (w <= 899) {
                body.classList.add('prism-tablet');
            } else {
                body.classList.add('prism-desktop');
            }
        }

        setViewportClass();

        var resizeTimer;
        window.addEventListener('resize', function () {
            clearTimeout(resizeTimer);
            resizeTimer = setTimeout(setViewportClass, 100);
        });
    }

})();
