---
name: redmine-theme-developer
description: Expert in Redmine 6.x theme development, focus on modern UI/UX using CSS-only overrides and theme.js enhancements.
---

# Redmine Theme Developer Skill

This skill encompasses the knowledge and best practices for developing modern, high-quality themes for Redmine 6.x.

## 1. Redmine 6.x Environment
- **Version:** Redmine 6.0+ (using Propshaft asset pipeline).
- **Theme Location:** `/themes/<theme_name>` (Note: In Redmine < 6.0, it was `public/themes/`).
- **Live Reloading:** In dockerized environments, `themes/` is typically bind-mounted. Changes to CSS/JS are reflected immediately.
- **Reference Code:** Use `.references/redmine` to explore default styling and templates.

## 2. Directory Structure
A standard Redmine theme must follow this structure:
```text
themes/
  +- <theme-name>/
       +- favicon/          (Optional: custom icons)
       +- javascripts/      (Optional: contains theme.js)
       +- stylesheets/      (Required: application.css)
```

## 3. Core Principles & Inheritance
- **Base Style:** Always inherit from the default Redmine styles using the Propshaft-compatible import:
  ```css
  @import url(../../../stylesheets/application.css);
  ```
- **Modernization:** Replace outdated table-based look with modern "Design Tokens" (CSS Variables).
- **CSS Variables:** Define tokens for colors, shadows, radii, and spacing to ensure consistency.

## 4. Modern UI Implementation (Modern Theme Patterns)
Refer to `themes/eurodyn-modern` for these patterns:
- **Typography:** Use modern fonts like 'Inter' via Google Fonts.
- **Top Menu:** Convert the legacy top-menu into a sleek, dark navigation bar.
- **Header Layout:** Use JavaScript in `theme.js` to unify the Header (Project title + widgets) into a flex container for better spacing.
- **Sidebar Enhancements:** Style the sidebar with subtle shadows, rounded corners, and clear typography.
- **No Yellow:** Replace the default yellow "issue" and "flash" backgrounds with modern accent colors and soft borders.
- **Tables:** Use `border-collapse: separate` and `border-radius` for a modern "card-like" table look.

## 5. JavaScript Enhancements (`theme.js`)
Redmine automatically loads `javascripts/theme.js` if it exists. Use it for:
- **Input Placeholders:** Adding `placeholder` attributes to search/jump inputs.
- **Icon Injection:** Inserting SVG icons into buttons and links.
- **Dynamic Layout:** Moving DOM elements (like `#quick-search`) into new containers for better layout control.
- **Custom Components:** Implementing hover-based dropdowns for account menus.
- **Label Cleaning:** Hiding redundant labels or text nodes (e.g., "Search:").

## 6. Reference Paths
- **Core Stylesheets:** `.references/redmine/app/assets/stylesheets/application.css`
- **Component Styling:** Use `.references/redmine/app/assets/themes/` to see how official alternate themes are structured.
