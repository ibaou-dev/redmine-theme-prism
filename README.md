# redmine-theme-prism

A modern, configurable theme for Redmine with dark mode, dynamic color branding, and per-user preferences.

This repository ships both components together — they are tightly coupled and must be installed as a pair:

| Directory | What it is | Where it goes |
|-----------|-----------|---------------|
| `theme/`  | CSS/JS theme files | `<redmine>/public/themes/prism/` |
| `plugin/` | Companion Rails plugin (settings, hooks, user prefs) | `<redmine>/plugins/redmine_prism/` |

## Features

- **Dynamic color branding** — set primary, accent, surface, background, and text colors from the admin UI; changes are applied as CSS custom properties at runtime
- **Dark mode** — auto (follows OS preference), manual toggle, or disabled
- **Per-user preferences** — each user can override display mode, compact view, and font size from their account page
- **Priority / tracker / status colors** — assign colors to each value; rendered as colored pills and left-border accents on issues
- **Typography** — configurable font family (defaults to Inter) and font size scale
- **Custom CSS injection** — append arbitrary CSS from the admin settings page
- **Lucide icons** — optional replacement of Redmine's default icon set

## Requirements

- Redmine 5.0 or higher

## Installation

```bash
cd /path/to/redmine

# 1. Clone this repository somewhere temporary
git clone https://github.com/ibaou-dev/redmine-theme-prism.git /tmp/redmine-theme-prism

# 2. Install the theme
cp -r /tmp/redmine-theme-prism/theme public/themes/prism

# 3. Install the companion plugin
cp -r /tmp/redmine-theme-prism/plugin plugins/redmine_prism

# 4. Run plugin migrations
bundle exec rake redmine:plugins:migrate NAME=redmine_prism RAILS_ENV=production

# 5. Restart Redmine
touch tmp/restart.txt
```

Or use the included install script:

```bash
git clone https://github.com/ibaou-dev/redmine-theme-prism.git /tmp/redmine-theme-prism
bash /tmp/redmine-theme-prism/plugin/install.sh /path/to/redmine
```

## Configuration

1. Go to **Administration > Plugins > Redmine Prism > Configure** (or **Administration > Settings > Prism Theme** tab)
2. Select the **Prism** theme under **Administration > Settings > Display**
3. Per-user preferences are available at **My Account > Display preferences**

## Updating

```bash
cd /tmp/redmine-theme-prism
git pull
bash plugin/install.sh /path/to/redmine
bundle exec rake redmine:plugins:migrate NAME=redmine_prism RAILS_ENV=production
touch /path/to/redmine/tmp/restart.txt
```

## License

GPL-2.0 — see [LICENSE](LICENSE)
