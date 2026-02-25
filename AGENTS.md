# Redmine Development Guidelines

This document outlines the approach and findings for developing with Redmine 6.1.1 in this environment.

## Environment Overview
- **Version:** Redmine 6.1.1 (Dockerized)
- **Base Directory:** `/usr/src/redmine`
- **Development Workflow:** 
    - `themes/` and `plugins/` directories are bind-mounted from the host to the container.
    - Changes made locally are reflected immediately in the running Redmine instance.
- **Reference Code:** A full copy of the Redmine source code is available at `.references/redmine` for exploration and style matching.

## Theme Development (Redmine 6.0+)

### 1. Location
Starting from Redmine 6.0, themes are located in the root `/themes` directory of the Redmine installation.
- **Old Path:** `public/themes/<theme_name>`
- **New Path:** `themes/<theme_name>`

### 2. Directory Structure
A standard theme should follow this structure:
```text
themes/
  +- <theme-name>/
       +- favicon/          (Optional: custom icons)
       +- javascripts/      (Optional: theme.js loaded automatically)
       +- stylesheets/      (Required: application.css)
```

### 3. Style Inheritance
To inherit from the default Redmine styles while taking advantage of the `propshaft` asset pipeline in Redmine 6.x, use the following import at the top of your `stylesheets/application.css`:

```css
@import url(../../../stylesheets/application.css);
```
*Note: This path resolves correctly within the Redmine asset pipeline structure.*

### 4. Custom JavaScript
Any JavaScript file placed at `javascripts/theme.js` will be automatically loaded on every page in Redmine.

## Reference Paths
- **Core Stylesheets:** `.references/redmine/app/assets/stylesheets/application.css`
- **Default Themes:** `.references/redmine/app/assets/themes/`
