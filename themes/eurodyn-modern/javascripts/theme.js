/* ============================================================
   EURODYN MODERN — Theme JavaScript
   Avatar hover dropdown & smooth UX enhancements
   ============================================================ */

(function () {
    'use strict';

    document.addEventListener('DOMContentLoaded', function () {

        // ─── Avatar Hover Dropdown for Account Menu ───
        var account = document.getElementById('account');
        if (!account) return;

        var accountLinks = account.querySelectorAll('li');
        if (accountLinks.length === 0) return;

        // Wrap account in a dropdown structure
        var wrapper = document.createElement('div');
        wrapper.className = 'em-account-dropdown';

        // Create trigger (avatar + username)
        var trigger = document.createElement('button');
        trigger.className = 'em-account-trigger';
        trigger.setAttribute('type', 'button');
        trigger.setAttribute('aria-expanded', 'false');

        // Try to find the logged-in username from #loggedas
        var loggedAs = document.getElementById('loggedas');
        var username = '';
        if (loggedAs) {
            var userLink = loggedAs.querySelector('a');
            if (userLink) {
                username = userLink.textContent.trim();
            }
        }

        // Build trigger content: avatar initials + name
        var initials = username ? username.charAt(0).toUpperCase() : '?';
        trigger.innerHTML =
            '<span class="em-avatar-circle">' + initials + '</span>' +
            '<span class="em-account-name">' + (username || 'Account') + '</span>' +
            '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M6 9l6 6 6-6"/></svg>';

        // Create dropdown panel
        var panel = document.createElement('div');
        panel.className = 'em-account-panel';

        // Move account links into the panel
        var ul = account.querySelector('ul');
        if (ul) {
            var clonedUl = ul.cloneNode(true);
            panel.appendChild(clonedUl);
        }

        wrapper.appendChild(trigger);
        wrapper.appendChild(panel);

        // Replace original account content
        account.innerHTML = '';
        account.appendChild(wrapper);

        // Toggle logic
        var hideTimeout;

        function showPanel() {
            clearTimeout(hideTimeout);
            panel.classList.add('em-visible');
            trigger.setAttribute('aria-expanded', 'true');
        }

        function hidePanel() {
            hideTimeout = setTimeout(function () {
                panel.classList.remove('em-visible');
                trigger.setAttribute('aria-expanded', 'false');
            }, 200);
        }

        wrapper.addEventListener('mouseenter', showPanel);
        wrapper.addEventListener('mouseleave', hidePanel);
        trigger.addEventListener('click', function (e) {
            e.stopPropagation();
            if (panel.classList.contains('em-visible')) {
                panel.classList.remove('em-visible');
                trigger.setAttribute('aria-expanded', 'false');
            } else {
                showPanel();
            }
        });

        // Close on outside click
        document.addEventListener('click', function (e) {
            if (!wrapper.contains(e.target)) {
                panel.classList.remove('em-visible');
                trigger.setAttribute('aria-expanded', 'false');
            }
        });

        // Hide #loggedas since we show the name in the dropdown trigger
        if (loggedAs) {
            loggedAs.style.display = 'none';
        }
    });

})();
