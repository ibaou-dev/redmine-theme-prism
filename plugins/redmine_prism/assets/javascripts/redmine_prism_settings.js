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

  // ── Live CSS variable preview ─────────────────────────────
  // Map hex input IDs → CSS custom property names on :root
  var cssVarMap = {
    'ps_primary_color':   '--prism-primary',
    'ps_accent_color':    '--prism-accent',
    'ps_surface_color':   '--prism-surface',
    'ps_header_bg_color': '--prism-header-bg',
    'ps_bg_color':        '--prism-bg',
    'ps_text_color':      '--prism-text',
    'ps_border_color':    '--prism-border'
  };

  function applyLivePreview(inputId, color) {
    var cssVar = cssVarMap[inputId];
    if (cssVar && isValidHex(color)) {
      document.documentElement.style.setProperty(cssVar, color);
    }
  }

  // ── Color preview bar ─────────────────────────────────────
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
    // Update swatch
    var swatchId = previewMap[inputId];
    if (swatchId) {
      var el = document.getElementById(swatchId);
      if (el) el.style.background = color;
    }
    // Update live CSS variable
    applyLivePreview(inputId, color);
    // Update WCAG badge if applicable
    updateContrastBadge(inputId, color);
  }

  // ── Color picker <-> hex text sync ───────────────────────
  function bindColorField(picker, hexInput) {
    if (!picker || !hexInput) return;

    picker.addEventListener('input', function () {
      hexInput.value = picker.value;
      updatePreview(hexInput.id, picker.value);
    });

    hexInput.addEventListener('change', function () {
      var val = normaliseHex(hexInput.value);
      hexInput.value = val;
      if (isValidHex(val)) {
        picker.value = val;
        updatePreview(hexInput.id, val);
      }
    });

    hexInput.addEventListener('keyup', function () {
      var val = normaliseHex(hexInput.value);
      if (isValidHex(val)) {
        picker.value = val;
        updatePreview(hexInput.id, val);
      }
    });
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
        hexInput.value = '';
        var picker = hexInput.previousElementSibling;
        if (picker && picker.type === 'color') picker.value = defaultColors[id];
        var swatchId = previewMap[id];
        if (swatchId) {
          var swatch = document.getElementById(swatchId);
          if (swatch) swatch.style.background = defaultColors[id];
        }
        // Reset live CSS var to default
        applyLivePreview(id, defaultColors[id]);
        // Reset contrast badge
        updateContrastBadge(id, defaultColors[id]);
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

  // ── WCAG Contrast Checker ─────────────────────────────────
  function relativeLuminance(hex) {
    if (!isValidHex(hex)) return 0;
    var r = parseInt(hex.slice(1, 3), 16) / 255;
    var g = parseInt(hex.slice(3, 5), 16) / 255;
    var b = parseInt(hex.slice(5, 7), 16) / 255;
    function lin(c) { return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4); }
    return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b);
  }

  function contrastRatio(hex1, hex2) {
    var l1 = relativeLuminance(hex1);
    var l2 = relativeLuminance(hex2);
    if (l1 < l2) { var t = l1; l1 = l2; l2 = t; }
    return (l1 + 0.05) / (l2 + 0.05);
  }

  // Which pairs to check: [bg input id, fg hex, badge element id]
  var contrastPairs = [
    { bgId: 'ps_primary_color',  fg: '#ffffff', badgeId: 'contrast-ps_primary_color',  label: 'Primary / white text' },
    { bgId: 'ps_accent_color',   fg: '#ffffff', badgeId: 'contrast-ps_accent_color',   label: 'Accent / white text' },
    { bgId: 'ps_bg_color',       fg: null,      badgeId: 'contrast-ps_bg_color',       label: 'BG / text', fgId: 'ps_text_color' },
    { bgId: 'ps_surface_color',  fg: null,      badgeId: 'contrast-ps_surface_color',  label: 'Surface / text', fgId: 'ps_text_color' }
  ];

  function renderContrastBadge(badgeEl, ratio, label) {
    var pass = ratio >= 4.5;
    var passLarge = ratio >= 3;
    var level = pass ? 'AA' : (passLarge ? 'AA Large' : 'Fail');
    var cls   = pass ? 'prism-contrast-pass' : (passLarge ? 'prism-contrast-partial' : 'prism-contrast-fail');
    badgeEl.className = 'prism-contrast-badge ' + cls;
    badgeEl.title = label + ': ' + ratio.toFixed(2) + ':1';
    badgeEl.textContent = ratio.toFixed(1) + ':1 ' + level;
  }

  function updateContrastBadge(changedId) {
    contrastPairs.forEach(function (pair) {
      if (changedId && pair.bgId !== changedId && pair.fgId !== changedId) return;
      var badgeEl = document.getElementById(pair.badgeId);
      if (!badgeEl) return;
      var bgInput = document.getElementById(pair.bgId);
      var bgColor = bgInput ? (normaliseHex(bgInput.value) || defaultColors[pair.bgId] || '#ffffff') : '#ffffff';
      var fgColor = pair.fg || (function () {
        var fgInput = document.getElementById(pair.fgId);
        return fgInput ? (normaliseHex(fgInput.value) || defaultColors[pair.fgId] || '#000000') : '#000000';
      })();
      if (!isValidHex(bgColor)) return;
      if (!isValidHex(fgColor)) return;
      var ratio = contrastRatio(bgColor, fgColor);
      renderContrastBadge(badgeEl, ratio, pair.label);
    });
  }

  function initContrastChecker() {
    // Initial render for all pairs
    updateContrastBadge(null);
  }

  // ── Preset export / import ────────────────────────────────
  function initPresetExportImport() {
    var exportBtn  = document.getElementById('prism-export-btn');
    var importBtn  = document.getElementById('prism-import-btn');
    var importFile = document.getElementById('prism-import-file');
    var statusEl   = document.getElementById('prism-import-status');

    if (exportBtn) {
      exportBtn.addEventListener('click', function () {
        var data = {};
        // Collect all named form inputs except the hidden authenticity token
        var inputs = document.querySelectorAll('#prism-settings input, #prism-settings select, #prism-settings textarea');
        inputs.forEach(function (input) {
          if (!input.name || input.name === 'authenticity_token') return;
          if (input.type === 'color') return; // skip pickers, only hex values
          if (input.type === 'checkbox') {
            data[input.name] = input.checked ? '1' : '0';
          } else {
            data[input.name] = input.value;
          }
        });
        var blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
        var url  = URL.createObjectURL(blob);
        var a    = document.createElement('a');
        a.href     = url;
        a.download = 'prism-settings.json';
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
        URL.revokeObjectURL(url);
      });
    }

    if (importBtn && importFile) {
      importBtn.addEventListener('click', function () { importFile.click(); });

      importFile.addEventListener('change', function () {
        var file = importFile.files[0];
        if (!file) return;
        var reader = new FileReader();
        reader.onload = function (e) {
          try {
            var data = JSON.parse(e.target.result);
            var imported = 0;
            Object.keys(data).forEach(function (name) {
              var input = document.querySelector('[name="' + name + '"]');
              if (!input) return;
              if (input.type === 'checkbox') {
                input.checked = data[name] === '1';
              } else {
                input.value = data[name];
                input.dispatchEvent(new Event('change'));
                input.dispatchEvent(new Event('keyup'));
              }
              imported++;
            });
            if (statusEl) {
              statusEl.textContent = '\u2713 Imported ' + imported + ' settings';
              statusEl.className = 'prism-import-status prism-import-ok';
            }
          } catch (err) {
            if (statusEl) {
              statusEl.textContent = '\u2717 Invalid JSON file';
              statusEl.className = 'prism-import-status prism-import-err';
            }
          }
        };
        reader.readAsText(file);
        importFile.value = '';
      });
    }
  }

  // ── Tab switching ─────────────────────────────────────────
  function initTabs() {
    var tabs   = document.querySelectorAll('.prism-tab');
    var panels = document.querySelectorAll('.prism-tab-panel');

    if (!tabs.length) return;

    var savedTab = sessionStorage.getItem('prism-settings-tab');

    tabs.forEach(function (tab) {
      tab.addEventListener('click', function (e) {
        e.preventDefault();
        activateTab(tab, tabs, panels);
        sessionStorage.setItem('prism-settings-tab', tab.dataset.tab);
      });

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
    var pickers = document.querySelectorAll('.prism-color-picker');
    pickers.forEach(function (picker) {
      var targetId = picker.dataset.target;
      var hexInput = targetId ? document.getElementById(targetId) : null;
      bindColorField(picker, hexInput);
    });

    initResetButton();
    initDarkStrategyToggle();
    initTabs();
    initContrastChecker();
    initPresetExportImport();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
