/* ============================================================
   PRISM — Theme JavaScript
   Dark mode toggle, avatar dropdown & smooth UX enhancements
   Theme: prism | Companion plugin: redmine_prism
   Version: 0.2.0
   ============================================================ */

(function () {
    'use strict';

    // ─── Dark Mode: run immediately to avoid FOUC ───────────────
    var THEME_KEY = 'prism-theme'; // stored values: 'light' | 'dark' | 'auto'

    function getStoredTheme() {
        try { return localStorage.getItem(THEME_KEY) || 'auto'; }
        catch (e) { return 'auto'; }
    }

    function resolveTheme(mode) {
        if (mode === 'dark') return 'dark';
        if (mode === 'light') return 'light';
        return (window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches)
            ? 'dark' : 'light';
    }

    function applyTheme(mode) {
        document.documentElement.setAttribute('data-theme', resolveTheme(mode));
    }

    // Apply immediately to prevent flash of wrong theme
    applyTheme(getStoredTheme());

    if (window.matchMedia) {
        window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', function () {
            if (getStoredTheme() === 'auto') {
                applyTheme('auto');
                updateToggleButton();
            }
        });
    }


    // ─── Feature flag helper ──────────────────────────────────────
    function featureEnabled(name) {
        return getComputedStyle(document.documentElement)
            .getPropertyValue('--prism-feature-' + name).trim() === '1';
    }

    // ─── DOM-dependent enhancements ─────────────────────────────
    document.addEventListener('DOMContentLoaded', function () {
        initThemeToggle();       // 1. Dark mode toggle
        initSearchWidget();      // 2. Desktop search refinement
        initAccountDropdown();   // 3. Avatar hover dropdown (before header, so wrapper exists)
        initHeaderLayout();      // 4. Header layout + top-menu merge
        initSidebarToggle();     // 5. Sidebar toggle icon + dynamic positioning
        initViewportClasses();   // 6. Viewport detection
        initMobileProjectJump(); // 7. Mobile project-jump overlay
        initMobileSearch();      // 8. Mobile search bar
        initIssueEditLinks();    // 9. Direct edit link on issue rows
        if (featureEnabled('typeahead')) initTypeaheadSelects(); // 10. Typeahead selects
        if (featureEnabled('alerts'))    initModalAlerts();      // 11. Modal alerts
    });


    // ─── Theme Toggle ────────────────────────────────────────────

    function themeLabel(mode) {
        if (mode === 'light') return 'Switch to dark mode';
        if (mode === 'dark')  return 'Switch to auto mode';
        return 'Switch to light mode';
    }

    function themeSvg(resolvedTheme) {
        if (resolvedTheme === 'dark') {
            return '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg>';
        }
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

        var account = document.getElementById('account');
        if (account) {
            topMenu.insertBefore(toggleBtn, account);
        } else {
            topMenu.appendChild(toggleBtn);
        }

        initFlyoutThemeToggle();
    }

    function initFlyoutThemeToggle() {
        var flyout = document.querySelector('.flyout-menu, .js-flyout-menu');
        if (!flyout) return;

        var flyoutToggle = document.createElement('button');
        flyoutToggle.className = 'prism-theme-toggle prism-flyout-theme-toggle';
        flyoutToggle.setAttribute('type', 'button');

        var mode = getStoredTheme();
        flyoutToggle.innerHTML = themeSvg(resolveTheme(mode));
        flyoutToggle.setAttribute('title', themeLabel(mode));
        flyoutToggle.setAttribute('aria-label', themeLabel(mode));
        flyoutToggle.setAttribute('data-mode', mode);

        flyoutToggle.addEventListener('click', function () {
            cycleTheme();
            var m = getStoredTheme();
            flyoutToggle.innerHTML = themeSvg(resolveTheme(m));
            flyoutToggle.setAttribute('title', themeLabel(m));
            flyoutToggle.setAttribute('aria-label', themeLabel(m));
            flyoutToggle.setAttribute('data-mode', m);
        });

        var avatar = flyout.querySelector('.flyout-menu__avatar');
        if (avatar && avatar.nextSibling) {
            flyout.insertBefore(flyoutToggle, avatar.nextSibling);
        } else if (avatar) {
            flyout.appendChild(flyoutToggle);
        } else {
            flyout.insertBefore(flyoutToggle, flyout.firstChild);
        }
    }


    // ─── Desktop Search Widget ───────────────────────────────────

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

        var title       = header.querySelector('h1');
        var quickSearch = document.getElementById('quick-search');
        var projectJump = document.getElementById('project-jump');

        if (!title && !quickSearch && !projectJump) return;

        if (title) {
            var logoUrl = getComputedStyle(document.documentElement)
                              .getPropertyValue('--prism-logo-url').trim();
            if (logoUrl && logoUrl !== 'none' && logoUrl.length > 5) {
                title.classList.add('has-logo');
            }
        }

        var headerTop     = document.createElement('div');
        headerTop.className = 'prism-header-top';

        var headerWidgets = document.createElement('div');
        headerWidgets.className = 'prism-header-widgets';

        if (quickSearch) headerWidgets.appendChild(quickSearch);
        if (projectJump) headerWidgets.appendChild(projectJump);

        // ── Merge #top-menu into #header ──────────────────────
        // Moves the entire top-menu content (nav links + toggle + account)
        // into the header row, then collapses the empty top-menu bar.
        var topMenu = document.getElementById('top-menu');
        if (topMenu) {
            // 1. Navigation links (My page, Projects, Help…)
            //    First <ul> in #top-menu holds the Redmine nav links.
            var topMenuUl = topMenu.querySelector('ul');
            if (topMenuUl && topMenuUl.children.length) {
                var headerNav = document.createElement('nav');
                headerNav.className = 'prism-header-nav';
                headerNav.appendChild(topMenuUl);   // move (preserves elements)
                // Insert right after h1
                if (title) {
                    headerTop.appendChild(title);
                    headerTop.appendChild(headerNav);
                } else {
                    headerTop.appendChild(headerNav);
                }
            } else {
                if (title) headerTop.appendChild(title);
            }

            // 2. Right-side actions (theme toggle + account dropdown)
            var headerActions = document.createElement('div');
            headerActions.className = 'prism-header-actions';

            var themeToggle = topMenu.querySelector('.prism-theme-toggle');
            if (themeToggle) headerActions.appendChild(themeToggle);

            var account = document.getElementById('account');
            if (account) headerActions.appendChild(account);

            headerTop.appendChild(headerWidgets);
            headerTop.appendChild(headerActions);

            // Collapse the now-empty top-menu
            topMenu.classList.add('prism-top-menu-merged');
        } else {
            // No top-menu (edge case): original two-element layout
            if (title) headerTop.appendChild(title);
            headerTop.appendChild(headerWidgets);
        }

        header.insertBefore(headerTop, header.firstChild);
    }


    // ─── Sidebar Toggle ─────────────────────────────────────────
    // The toggle is repositioned by JS to always sit at the vertical
    // centre of the viewport, at the boundary between content and sidebar.
    //
    // • Expanded sidebar  → button sits at the content-side edge of the sidebar
    // • Collapsed sidebar → button sits at the viewport edge (same side)
    //
    // Uses position:fixed so it works regardless of sidebar overflow:hidden,
    // sticky context, or any ancestor constraint.

    function initSidebarToggle() {
        var panel  = document.getElementById('sidebar-switch-panel');
        var btn    = document.getElementById('sidebar-switch-button');
        var main   = document.getElementById('main');
        if (!panel || !main) return;

        var isLeft = document.documentElement.classList.contains('prism-sidebar-left');

        // Chevron SVGs — pointing inward = "close", outward = "open"
        // Right sidebar: close = chevrons-right (›), open = chevrons-left (‹)
        // Left  sidebar: close = chevrons-left  (‹), open = chevrons-right (›)
        var svgClose = // arrow pointing toward the sidebar (push it away)
            '<svg width="12" height="12" viewBox="0 0 24 24" fill="none" ' +
            'stroke="currentColor" stroke-width="2.5" stroke-linecap="round" ' +
            'stroke-linejoin="round" aria-hidden="true">' +
            (isLeft ? '<polyline points="9 18 15 12 9 6"/>' : '<polyline points="15 18 9 12 15 6"/>') +
            '</svg>';
        var svgOpen = // arrow pointing away from the sidebar (pull it out)
            '<svg width="12" height="12" viewBox="0 0 24 24" fill="none" ' +
            'stroke="currentColor" stroke-width="2.5" stroke-linecap="round" ' +
            'stroke-linejoin="round" aria-hidden="true">' +
            (isLeft ? '<polyline points="15 18 9 12 15 6"/>' : '<polyline points="9 18 15 12 9 6"/>') +
            '</svg>';

        function setIcon(collapsed) {
            if (btn) btn.innerHTML = collapsed ? svgOpen : svgClose;
        }

        function reposition() {
            var sidebar   = document.getElementById('sidebar');
            var collapsed = main.classList.contains('collapsedsidebar');

            // Force fixed + vertical centre — always
            panel.style.position  = 'fixed';
            panel.style.top       = '50%';
            panel.style.transform = 'translateY(-50%)';
            panel.style.zIndex    = '200';
            panel.style.padding   = '0';
            panel.style.overflow  = 'visible';

            if (isLeft) {
                // Left sidebar: button protrudes from the RIGHT edge of sidebar
                if (collapsed || !sidebar) {
                    panel.style.left  = '0';
                    panel.style.right = '';
                } else {
                    var r = sidebar.getBoundingClientRect();
                    panel.style.left  = r.right + 'px';
                    panel.style.right = '';
                }
            } else {
                // Right sidebar (default): button protrudes from the LEFT edge of sidebar
                if (collapsed || !sidebar) {
                    panel.style.right = '0';
                    panel.style.left  = '';
                } else {
                    var r = sidebar.getBoundingClientRect();
                    panel.style.right = (window.innerWidth - r.left) + 'px';
                    panel.style.left  = '';
                }
            }

            setIcon(collapsed);
        }

        // Initial position + icon
        reposition();

        // Reposition whenever Redmine toggles the collapsedsidebar class on #main
        var mo = new MutationObserver(function () {
            setTimeout(reposition, 50); // small delay for CSS transition
        });
        mo.observe(main, { attributes: true, attributeFilter: ['class'] });

        // Reposition on window resize
        var resizeTimer;
        window.addEventListener('resize', function () {
            clearTimeout(resizeTimer);
            resizeTimer = setTimeout(reposition, 100);
        });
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

        var ul = account.querySelector('ul');
        if (ul) {
            panel.appendChild(ul.cloneNode(true));
            ul.setAttribute('data-prism-original', 'true');
        }

        wrapper.appendChild(trigger);
        wrapper.appendChild(panel);
        account.insertBefore(wrapper, account.firstChild);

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
            document.body.classList.remove('prism-mobile', 'prism-tablet', 'prism-desktop');
            if (w <= 480) {
                document.body.classList.add('prism-mobile');
            } else if (w <= 899) {
                document.body.classList.add('prism-tablet');
            } else {
                document.body.classList.add('prism-desktop');
            }
        }

        setViewportClass();

        var resizeTimer;
        window.addEventListener('resize', function () {
            clearTimeout(resizeTimer);
            resizeTimer = setTimeout(setViewportClass, 100);
        });
    }


    // ─── Mobile Project-Jump: dim overlay when open ───────────────
    // The native drdn.js toggles .expanded via jQuery — we watch via
    // MutationObserver and add html.prism-pj-open for the CSS backdrop.

    function initMobileProjectJump() {
        var pj = document.getElementById('project-jump');
        if (!pj) return;

        var html = document.documentElement;

        var observer = new MutationObserver(function () {
            if (pj.classList.contains('expanded')) {
                html.classList.add('prism-pj-open');
            } else {
                html.classList.remove('prism-pj-open');
            }
        });

        observer.observe(pj, { attributes: true, attributeFilter: ['class'] });
    }


    // ─── Mobile Search: icon button + slide-down search bar ──────

    function initMobileSearch() {
        var header = document.getElementById('header');
        if (!header) return;

        // ── Search button (magnifier icon) ────────────────────────
        var searchBtn = document.createElement('button');
        searchBtn.id        = 'prism-search-btn';
        searchBtn.className = 'prism-search-btn';
        searchBtn.setAttribute('type', 'button');
        searchBtn.setAttribute('aria-label', 'Search');
        searchBtn.setAttribute('aria-expanded', 'false');
        searchBtn.innerHTML =
            '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" ' +
            'stroke="currentColor" stroke-width="2" stroke-linecap="round" ' +
            'stroke-linejoin="round" aria-hidden="true">' +
            '<circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/>' +
            '</svg>';

        header.appendChild(searchBtn);

        // ── Search bar panel ──────────────────────────────────────
        var searchBar = document.createElement('div');
        searchBar.id = 'prism-search-bar';
        searchBar.setAttribute('hidden', '');
        searchBar.setAttribute('role', 'search');

        // Use Redmine's search endpoint (GET /search?q=...)
        searchBar.innerHTML =
            '<form action="/search" method="get">' +
            '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" ' +
            'stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" ' +
            'class="prism-search-bar-icon"><circle cx="11" cy="11" r="8"/>' +
            '<line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>' +
            '<input type="text" name="q" id="prism-search-q" ' +
            'placeholder="Search Redmine..." autocomplete="off" autocorrect="off">' +
            '<button type="submit" class="prism-search-submit" aria-label="Go">' +
            '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" ' +
            'stroke-width="2.5" stroke-linecap="round" aria-hidden="true">' +
            '<polyline points="9 18 15 12 9 6"/></svg></button>' +
            '</form>';

        header.appendChild(searchBar);

        // ── Toggle logic ──────────────────────────────────────────
        var searchInput = searchBar.querySelector('#prism-search-q');
        var isOpen = false;

        function openSearch() {
            // Close flyout if open
            document.documentElement.classList.remove('flyout-is-active');

            searchBar.removeAttribute('hidden');
            searchBtn.setAttribute('aria-expanded', 'true');
            searchBtn.classList.add('prism-search-btn--active');
            isOpen = true;
            // Small delay so the element is rendered before focus
            setTimeout(function () { searchInput.focus(); }, 50);
        }

        function closeSearch() {
            searchBar.setAttribute('hidden', '');
            searchBtn.setAttribute('aria-expanded', 'false');
            searchBtn.classList.remove('prism-search-btn--active');
            isOpen = false;
        }

        searchBtn.addEventListener('click', function (e) {
            e.stopPropagation();
            isOpen ? closeSearch() : openSearch();
        });

        // Escape key closes search bar
        document.addEventListener('keydown', function (e) {
            if (e.key === 'Escape' && isOpen) {
                closeSearch();
                searchBtn.focus();
            }
        });

        // Click outside closes search bar
        document.addEventListener('click', function (e) {
            if (isOpen && !searchBar.contains(e.target) && e.target !== searchBtn) {
                closeSearch();
            }
        });
    }


    // ─── Issue Table: Direct Edit Links ──────────────────────────
    // Injects a pencil icon before the three-dots context-menu button in
    // every issue list row, giving logged-in users one-click access to
    // the edit form without opening the context menu first.

    function initIssueEditLinks() {
        // Only for logged-in users
        if (!document.getElementById('loggedas')) return;

        // Detect Redmine root path for sub-path deployments
        var rootPath = '';
        var meta = document.querySelector('meta[name="relative-url-root"]');
        if (meta) rootPath = meta.getAttribute('content') || '';

        var editSvg =
            '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" ' +
            'stroke="currentColor" stroke-width="2" stroke-linecap="round" ' +
            'stroke-linejoin="round" aria-hidden="true">' +
            '<path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"/>' +
            '<path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z"/>' +
            '</svg>';

        function addEditLinks() {
            document.querySelectorAll('table.list.issues tr.issue').forEach(function (tr) {
                if (tr.querySelector('.prism-edit-link')) return;  // already processed

                var buttonsCell = tr.querySelector('td.buttons');
                if (!buttonsCell) return;

                var issueId = tr.id.replace('issue-', '');
                if (!issueId || isNaN(issueId)) return;

                var a = document.createElement('a');
                a.href      = rootPath + '/issues/' + issueId + '/edit';
                a.className = 'icon-only prism-edit-link';
                a.title     = 'Edit';
                a.setAttribute('aria-label', 'Edit issue #' + issueId);
                a.innerHTML = editSvg;

                var ctx = buttonsCell.querySelector('.js-contextmenu');
                if (ctx) buttonsCell.insertBefore(a, ctx);
                else     buttonsCell.appendChild(a);
            });
        }

        addEditLinks();

        // Re-run after AJAX updates (pagination, sort, filter)
        var mo = new MutationObserver(function (muts) {
            var dirty = muts.some(function (m) {
                return Array.from(m.addedNodes).some(function (n) {
                    return n.nodeType === 1 &&
                        ((n.matches && n.matches('tr.issue')) ||
                         (n.querySelector && n.querySelector('tr.issue')));
                });
            });
            if (dirty) setTimeout(addEditLinks, 50);
        });
        var content = document.getElementById('content');
        if (content) mo.observe(content, { childList: true, subtree: true });
    }


    // ─── Typeahead Selects ────────────────────────────────────────
    // Replaces qualifying <select> elements with a text-input + dropdown
    // that filters options as the user types. The original <select> stays
    // hidden and gets updated so form submission is unaffected.
    //
    // The dropdown uses position:fixed + JS viewport coordinates so it
    // escapes overflow:hidden ancestors (e.g. Redmine's .tabular p rows).

    var TA_ATTR     = 'data-prism-ta';  // marks already-processed selects
    var TA_DEBOUNCE = 200;              // ms before filtering

    function shouldEnhanceSelect(sel) {
        if (sel.multiple)                        return false;  // multi-select unsupported
        if (sel.hasAttribute(TA_ATTR))           return false;  // already done
        if (sel.closest('#project-jump'))        return false;  // has its own autocomplete
        if (sel.closest('.prism-ta-wrapper'))    return false;  // already wrapped
        if (sel.id && sel.id.startsWith('drdn')) return false;  // drdn widgets
        if (sel.options.length < 2)              return false;  // pointless for 0–1 options
        return true;
    }

    function buildOptionsList(sel) {
        return Array.from(sel.options).map(function (opt) {
            return { value: opt.value, label: opt.text.trim(), disabled: opt.disabled, selected: opt.selected };
        });
    }

    function highlightMatch(text, query) {
        if (!query) return escapeHtml(text);
        var idx = text.toLowerCase().indexOf(query.toLowerCase());
        if (idx === -1) return escapeHtml(text);
        return escapeHtml(text.slice(0, idx)) +
               '<mark class="prism-ta-match">' + escapeHtml(text.slice(idx, idx + query.length)) + '</mark>' +
               escapeHtml(text.slice(idx + query.length));
    }

    function escapeHtml(s) {
        return s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
    }

    // ── Shared floating list (one per page, re-used) ──────────
    // Appended to document.body so it escapes all overflow:hidden ancestors.
    var taFloatingList = null;
    var taActiveClose  = null;   // close() fn of currently open widget

    function getFloatingList() {
        if (!taFloatingList) {
            taFloatingList = document.createElement('ul');
            taFloatingList.className = 'prism-ta-list';
            taFloatingList.setAttribute('role', 'listbox');
            taFloatingList.hidden = true;
            document.body.appendChild(taFloatingList);
        }
        return taFloatingList;
    }

    // Position the floating list below (or above) the wrapper, viewport-aware.
    // Uses position:fixed to escape any overflow:hidden ancestor (e.g. .tabular p).
    function positionList(wrapper) {
        var list = taFloatingList;
        var r    = wrapper.getBoundingClientRect();
        var vpW  = window.innerWidth;
        var vpH  = window.innerHeight;
        var maxH = 220;

        list.style.position  = 'fixed';
        list.style.minWidth  = r.width + 'px';
        list.style.maxWidth  = Math.min(320, vpW - 16) + 'px';

        // Vertical: prefer below, flip above if not enough room
        // (fixed positioning = viewport coords, no scroll offset needed)
        var below = vpH - r.bottom - 4;
        var above = r.top - 4;
        if (below >= 80 || below >= above) {
            list.style.top    = (r.bottom + 2) + 'px';
            list.style.bottom = 'auto';
            list.style.maxHeight = Math.min(maxH, below) + 'px';
        } else {
            list.style.bottom = 'auto';
            list.style.top    = (r.top - Math.min(maxH, above) - 2) + 'px';
            list.style.maxHeight = Math.min(maxH, above) + 'px';
        }

        // Horizontal: align left edge of wrapper, flip if overflow right
        if (r.left + r.width > vpW - 8) {
            list.style.left  = 'auto';
            list.style.right = (vpW - r.right) + 'px';
        } else {
            list.style.left  = r.left + 'px';
            list.style.right = 'auto';
        }
    }

    function enhanceSelect(sel) {
        if (!shouldEnhanceSelect(sel)) return;
        sel.setAttribute(TA_ATTR, 'done');
        sel.style.display = 'none';

        var options     = buildOptionsList(sel);
        var selectedOpt = options.find(function (o) { return o.selected; }) || null;
        var currentVal  = sel.value;
        var debounceTimer = null;
        var activeIdx     = -1;
        var isOpen        = false;

        // Detect placeholder: first option with value === '' is treated as a
        // placeholder — shown via input.placeholder, never as input.value.
        var placeholderOpt = (options[0] && options[0].value === '') ? options[0] : null;

        // ── Build widget DOM ──────────────────────────────────
        var wrapper = document.createElement('div');
        wrapper.className = 'prism-ta-wrapper';
        wrapper.setAttribute('role', 'combobox');
        wrapper.setAttribute('aria-expanded', 'false');
        wrapper.setAttribute('aria-haspopup', 'listbox');

        var input = document.createElement('input');
        input.type         = 'text';
        input.className    = 'prism-ta-input';
        input.autocomplete = 'off';
        input.spellcheck   = false;
        input.setAttribute('aria-autocomplete', 'list');
        // Chevron is a CSS background-image on the input itself (never outside the border)

        // ── Sync input display to current selection ───────────
        function syncInput() {
            if (currentVal === '' && placeholderOpt) {
                input.value       = '';
                input.placeholder = placeholderOpt.label;
            } else {
                var opt = options.find(function (o) { return o.value === currentVal; });
                input.value       = opt ? opt.label : '';
                input.placeholder = placeholderOpt ? placeholderOpt.label : '';
            }
        }
        syncInput();

        wrapper.appendChild(input);
        sel.parentNode.insertBefore(wrapper, sel.nextSibling);

        // ── List rendering ────────────────────────────────────
        function renderList(query) {
            var list = getFloatingList();
            list.innerHTML = '';
            activeIdx = -1;
            var q = (query || '').trim().toLowerCase();
            var matched = options.filter(function (o) {
                return !q || o.label.toLowerCase().includes(q);
            });
            if (!matched.length) {
                var empty = document.createElement('li');
                empty.className   = 'prism-ta-empty';
                empty.textContent = 'No matches';
                list.appendChild(empty);
                return;
            }
            matched.forEach(function (o) {
                var li = document.createElement('li');
                li.className = 'prism-ta-option' +
                    (o.disabled  ? ' prism-ta-disabled'  : '') +
                    (o.value === currentVal ? ' prism-ta-selected' : '');
                li.setAttribute('role', 'option');
                li.setAttribute('aria-selected', String(o.value === currentVal));
                li.dataset.value = o.value;
                li.dataset.label = o.label;
                li.innerHTML = highlightMatch(o.label, q);
                if (!o.disabled) {
                    li.addEventListener('mousedown', function (e) {
                        e.preventDefault();
                        selectOption(o.value, o.label);
                        closeList();
                    });
                }
                list.appendChild(li);
            });
        }

        function openList(query) {
            // Close any other open widget first
            if (taActiveClose && taActiveClose !== closeList) taActiveClose();
            taActiveClose = closeList;

            renderList(query);
            var list = getFloatingList();
            list.hidden = false;
            positionList(wrapper);
            wrapper.setAttribute('aria-expanded', 'true');
            isOpen = true;
        }

        function closeList() {
            if (!isOpen) return;
            var list = getFloatingList();
            list.hidden = true;
            wrapper.setAttribute('aria-expanded', 'false');
            activeIdx = -1;
            isOpen = false;
            if (taActiveClose === closeList) taActiveClose = null;
        }

        function selectOption(value, label) {
            currentVal  = value;
            sel.value   = value;
            sel.dispatchEvent(new Event('change', { bubbles: true }));
            // Keep selectedOpt in sync
            selectedOpt = options.find(function (o) { return o.value === value; }) || null;
            syncInput();
        }

        function moveFocus(dir) {
            var list  = getFloatingList();
            var items = list.querySelectorAll('.prism-ta-option:not(.prism-ta-disabled)');
            if (!items.length) return;
            var prev  = activeIdx;
            activeIdx = Math.max(0, Math.min(items.length - 1, activeIdx + dir));
            if (prev >= 0 && items[prev]) items[prev].classList.remove('prism-ta-active');
            if (items[activeIdx]) {
                items[activeIdx].classList.add('prism-ta-active');
                items[activeIdx].scrollIntoView({ block: 'nearest' });
            }
        }

        // ── Events ────────────────────────────────────────────

        // Open only on explicit user click (NOT on programmatic autofocus)
        input.addEventListener('click', function () {
            if (isOpen) closeList();
            else        openList('');
        });

        input.addEventListener('input', function () {
            clearTimeout(debounceTimer);
            debounceTimer = setTimeout(function () {
                openList(input.value);
            }, TA_DEBOUNCE);
        });

        input.addEventListener('keydown', function (e) {
            if (!isOpen) {
                if (e.key === 'ArrowDown' || e.key === 'Enter') { openList(''); e.preventDefault(); }
                return;
            }
            if      (e.key === 'ArrowDown') { e.preventDefault(); moveFocus(1); }
            else if (e.key === 'ArrowUp')   { e.preventDefault(); moveFocus(-1); }
            else if (e.key === 'Enter') {
                e.preventDefault();
                var list   = getFloatingList();
                var active = list.querySelector('.prism-ta-active');
                if (active) selectOption(active.dataset.value, active.dataset.label);
                closeList();
            }
            else if (e.key === 'Escape') {
                closeList();
                syncInput();
            }
            else if (e.key === 'Tab') { closeList(); }
        });

        input.addEventListener('blur', function () {
            setTimeout(function () {
                if (!isOpen) return;
                closeList();
                // If typed text matches an option, select it; otherwise revert
                var match = options.find(function (o) {
                    return o.label.toLowerCase() === input.value.trim().toLowerCase();
                });
                if (match) selectOption(match.value, match.label);
                else syncInput();
            }, 150);
        });

        // Sync if external JS changes the underlying select value
        sel.addEventListener('change', function () {
            if (sel.value === currentVal) return;
            currentVal  = sel.value;
            selectedOpt = options.find(function (o) { return o.value === currentVal; }) || null;
            syncInput();
        });
    }

    // Close open dropdown on outside click or scroll
    document.addEventListener('click', function (e) {
        if (taActiveClose && taFloatingList && !taFloatingList.contains(e.target) &&
            !e.target.closest('.prism-ta-wrapper')) {
            taActiveClose();
        }
    });

    document.addEventListener('scroll', function () {
        if (!taFloatingList || taFloatingList.hidden) return;
        var openWrapper = document.querySelector('.prism-ta-wrapper[aria-expanded="true"]');
        if (openWrapper) positionList(openWrapper);
        else if (taActiveClose) taActiveClose();   // wrapper scrolled out of view
    }, { passive: true, capture: true });

    function enhanceAllSelects() {
        document.querySelectorAll('select').forEach(enhanceSelect);
    }

    function initTypeaheadSelects() {
        enhanceAllSelects();

        // Re-enhance after Rails UJS AJAX responses (tracker change reloads form fields)
        document.addEventListener('ajax:complete', function () {
            setTimeout(enhanceAllSelects, 100);
        });

        // MutationObserver for dynamically inserted selects
        var mo = new MutationObserver(function (mutations) {
            var dirty = false;
            mutations.forEach(function (m) {
                m.addedNodes.forEach(function (node) {
                    if (node.nodeType !== 1) return;
                    if (node.tagName === 'SELECT' && shouldEnhanceSelect(node)) dirty = true;
                    else if (node.querySelectorAll && node.querySelectorAll('select').length) dirty = true;
                });
            });
            if (dirty) setTimeout(enhanceAllSelects, 50);
        });
        mo.observe(document.body, { childList: true, subtree: true });
    }


    // ─── Modal Alerts ─────────────────────────────────────────────
    // Replaces window.alert() with a styled modal.
    // Replaces window.confirm() on Rails data-confirm elements with a
    // confirmation modal (async, uses Rails.confirm override).

    var prismModal = null;

    function buildModal() {
        if (prismModal) return;

        var overlay = document.createElement('div');
        overlay.id        = 'prism-modal-overlay';
        overlay.className = 'prism-modal-overlay';
        overlay.setAttribute('hidden', '');
        overlay.setAttribute('role', 'dialog');
        overlay.setAttribute('aria-modal', 'true');
        overlay.setAttribute('aria-labelledby', 'prism-modal-msg');

        overlay.innerHTML =
            '<div class="prism-modal">' +
              '<p class="prism-modal-msg" id="prism-modal-msg"></p>' +
              '<div class="prism-modal-actions">' +
                '<button class="prism-modal-ok btn" type="button">OK</button>' +
                '<button class="prism-modal-cancel btn" type="button">Cancel</button>' +
              '</div>' +
            '</div>';

        document.body.appendChild(overlay);

        var msgEl    = overlay.querySelector('.prism-modal-msg');
        var okBtn    = overlay.querySelector('.prism-modal-ok');
        var cancelBtn = overlay.querySelector('.prism-modal-cancel');
        var callback = null;

        function open(msg, isConfirm, onOk) {
            msgEl.textContent = msg;
            cancelBtn.hidden  = !isConfirm;
            callback          = onOk || null;
            overlay.removeAttribute('hidden');
            okBtn.focus();
        }

        function close(confirmed) {
            overlay.setAttribute('hidden', '');
            if (confirmed && typeof callback === 'function') callback();
            callback = null;
        }

        okBtn.addEventListener('click',     function () { close(true);  });
        cancelBtn.addEventListener('click', function () { close(false); });

        overlay.addEventListener('click', function (e) {
            if (e.target === overlay) close(false); // backdrop click = cancel
        });

        document.addEventListener('keydown', function (e) {
            if (overlay.hasAttribute('hidden')) return;
            if (e.key === 'Escape')  { e.preventDefault(); close(false); }
            if (e.key === 'Enter')   { e.preventDefault(); close(true);  }
        });

        prismModal = { open: open };
    }

    function initModalAlerts() {
        buildModal();

        // ── Override window.alert ─────────────────────────────
        window.alert = function (msg) {
            prismModal.open(String(msg || ''), false, null);
        };

        // ── Override Rails.confirm for data-confirm elements ──
        if (window.Rails) {
            window.Rails.confirm = function (message, element) {
                prismModal.open(String(message || ''), true, function () {
                    // Remove data-confirm so re-click doesn't loop
                    element.removeAttribute('data-confirm');
                    element.click();
                });
                return false; // Prevent Rails default (synchronous confirm)
            };
        }

        // ── Scan for inline onclick confirm() calls ───────────
        // Convert onclick="return confirm('msg')" links to data-confirm
        document.querySelectorAll('[onclick]').forEach(function (el) {
            var onclick = el.getAttribute('onclick') || '';
            var match   = onclick.match(/^return\s+confirm\(['"](.+?)['"]\)\s*$/);
            if (match) {
                el.removeAttribute('onclick');
                el.setAttribute('data-confirm', match[1]);
            }
        });
    }

})();
