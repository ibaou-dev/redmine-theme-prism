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
  // Map hex input IDs → preview swatch IDs
  var previewMap = {
    'ps_primary_color':    'preview-ps_primary_color',
    'ps_accent_color':     'preview-ps_accent_color',
    'ps_surface_color':    'preview-ps_surface_color',
    'ps_header_bg_color':  'preview-ps_header_bg_color',
    'ps_bg_color':         'preview-ps_bg_color',
    'ps_text_color':       'preview-ps_text_color',
    'ps_border_color':     'preview-ps_border_color'
  };

  // Default placeholder colors for reset
  var defaultColors = {
    'ps_primary_color':   '#1a1f36',
    'ps_accent_color':    '#4c6ef5',
    'ps_surface_color':   '#ffffff',
    'ps_header_bg_color': '#ffffff',
    'ps_bg_color':        '#f1f3f5',
    'ps_text_color':      '#1e293b',
    'ps_border_color':    '#e2e8f0'
  };

  function updatePreview(inputId, color) {
    var swatchId = previewMap[inputId];
    if (!swatchId) return;
    var el = document.getElementById(swatchId);
    if (el) el.style.background = color;
  }

  // ── Reset colors to defaults ──────────────────────────────
  function initResetButton() {
    var btn = document.querySelector('[data-action="reset-colors"]');
    if (!btn) return;

    btn.addEventListener('click', function (e) {
      e.preventDefault();
      Object.keys(defaultColors).forEach(function (id) {
        var hexInput = document.getElementById(id);
        if (!hexInput) return;
        hexInput.value = '';           // empty = use theme default
        // Reset picker to default visual
        var picker = hexInput.previousElementSibling;
        if (picker && picker.type === 'color') picker.value = defaultColors[id];
        // Reset preview swatch
        var swatchId = previewMap[id];
        if (swatchId) {
          var swatch = document.getElementById(swatchId);
          if (swatch) swatch.style.background = defaultColors[id];
        }
      });
    });
  }

  // ── Dark mode strategy toggle ─────────────────────────────
  function initDarkStrategyToggle() {
    var sel = document.getElementById('prism_dark_strategy');
    var box = document.getElementById('prism-dark-manual-colors');
    if (!sel || !box) return;

    sel.addEventListener('change', function () {
      if (sel.value === 'manual') {
        box.classList.remove('prism-hidden');
      } else {
        box.classList.add('prism-hidden');
      }
    });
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
    allTabs.forEach(function (t) { t.classList.remove('active'); });
    allPanels.forEach(function (p) { p.classList.remove('active'); });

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

    initResetButton();
    initDarkStrategyToggle();
    initTabs();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
