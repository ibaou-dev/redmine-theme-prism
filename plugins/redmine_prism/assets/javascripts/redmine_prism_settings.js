/* ============================================================
   Redmine Prism — Settings page JavaScript
   ============================================================ */

(function () {
  'use strict';

  // ── Helpers ─────────────────────────────────────────────
  function isValidHex(val) {
    return /^#[0-9a-fA-F]{6}$/.test(val);
  }

  function normaliseHex(val) {
    val = val.trim();
    if (val && !val.startsWith('#')) val = '#' + val;
    return val;
  }

  // ── Color picker <-> hex text sync ───────────────────────
  function bindColorField(picker, hexInput) {
    if (!picker || !hexInput) return;

    // Picker → text
    picker.addEventListener('input', function () {
      hexInput.value = picker.value;
      updatePreview(hexInput.id, picker.value);
    });

    // Text → picker (on blur/change)
    hexInput.addEventListener('change', function () {
      var val = normaliseHex(hexInput.value);
      hexInput.value = val;
      if (isValidHex(val)) {
        picker.value = val;
        updatePreview(hexInput.id, val);
      }
    });

    // Also update on keyup for live feedback
    hexInput.addEventListener('keyup', function () {
      var val = normaliseHex(hexInput.value);
      if (isValidHex(val)) {
        picker.value = val;
        updatePreview(hexInput.id, val);
      }
    });
  }

  // ── Color preview bar ─────────────────────────────────────
  var previewMap = {
    'settings_primary_color': 'preview-primary',
    'settings_accent_color':  'preview-accent',
    'settings_surface_color': 'preview-surface',
    'settings_bg_color':      'preview-bg',
    'settings_text_color':    'preview-text'
  };

  function updatePreview(inputId, color) {
    var swatchId = previewMap[inputId];
    if (!swatchId) return;
    var el = document.getElementById(swatchId);
    if (el) el.style.background = color;
  }

  // ── Tab switching ─────────────────────────────────────────
  function initTabs() {
    var tabs   = document.querySelectorAll('.prism-tab');
    var panels = document.querySelectorAll('.prism-tab-panel');

    if (!tabs.length) return;

    // Restore last active tab from sessionStorage
    var savedTab = sessionStorage.getItem('prism-settings-tab');

    tabs.forEach(function (tab) {
      tab.addEventListener('click', function (e) {
        e.preventDefault();
        activateTab(tab, tabs, panels);
        sessionStorage.setItem('prism-settings-tab', tab.dataset.tab);
      });

      // Restore saved tab
      if (savedTab && tab.dataset.tab === savedTab) {
        activateTab(tab, tabs, panels);
      }
    });
  }

  function activateTab(activeTab, allTabs, allPanels) {
    // Deactivate all
    allTabs.forEach(function (t) { t.classList.remove('active'); });
    allPanels.forEach(function (p) { p.classList.remove('active'); });

    // Activate selected
    activeTab.classList.add('active');
    var panelId = 'prism-tab-' + activeTab.dataset.tab;
    var panel   = document.getElementById(panelId);
    if (panel) panel.classList.add('active');
  }

  // ── Init ──────────────────────────────────────────────────
  function init() {
    // Wire up all color picker pairs
    var pickers = document.querySelectorAll('.prism-color-picker');
    pickers.forEach(function (picker) {
      var targetId  = picker.dataset.target;
      var hexInput  = targetId ? document.getElementById(targetId) : null;
      bindColorField(picker, hexInput);
    });

    // Tabs
    initTabs();
  }

  // Run after DOM is ready
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
