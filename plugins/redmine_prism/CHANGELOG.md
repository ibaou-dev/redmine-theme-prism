# Changelog

All notable changes to **Prism** (theme `themes/prism` + companion plugin
`redmine_prism`) are documented here. The two ship together — the published
repository at `ibaou-dev/redmine-theme-prism` bundles them under `theme/` and
`plugin/`.

Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/);
versioning: [SemVer](https://semver.org/).

---

## [Unreleased]

### Fixed

- Sidebar toggle button: restyled to match the Prism design system, with a
  fixed-position pill on the viewport edge and a peek-out hover. Mirrors
  correctly under `html.prism-sidebar-left`.
- Dark mode — Gantt chart: header columns, non-working days, subject list,
  task bars (todo/late/done/parent), and selected-column highlight now use
  Prism tokens instead of browser defaults.
- Dark mode — Activity feed: section headings (`h3`) now inherit the page
  background instead of rendering with a hardcoded light colour.
- Dark mode — Table list / hover states: `--prism-accent-light` was missing
  from the dark token block, causing hover and selected-row highlights to
  fall back to the light-mode value (near-invisible on dark surfaces).

---

## [1.0.0] — 2026-04-12

Initial public release of the bundled Prism theme + companion plugin.

- Theme: design-token system (`--prism-*`), dark mode, dynamic colour branding,
  status/priority/tracker pills, configurable typography, optional left
  sidebar and sticky table headers, optional Lucide icon set.
- Plugin: admin settings panel, per-user account preferences, view hooks,
  user-preferences migration.
- Publishing: `scripts/publish-prism.sh` bundles theme + plugin and force-pushes
  a single squashed release to `ibaou-dev/redmine-theme-prism`.
