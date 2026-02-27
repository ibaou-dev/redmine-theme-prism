# Redmine Development Guidelines

This document outlines the approach for developing in this Redmine 6.1.1 environment.

## Environment Overview
- **Version:** Redmine 6.1.1 (Dockerized)
- **Base Directory:** `/usr/src/redmine`
- **Development Workflow:** 
    - `themes/` and `plugins/` directories are bind-mounted.
    - Changes made locally are reflected immediately.
- **Reference Code:** Full source available at `.references/redmine`.

## Special Skills
For specialized development tasks, refer to the following local skills:
- **Redmine Theme Developer (`.agents/skills/redmine-theme-developer`):** Guidelines for modernizing the UI/UX, using CSS tokens, and JavaScript enhancements.
- **Redmine CLI (`.agents/skills/redmine-cli`):** Tools and commands for managing the Redmine instance.

## Implementation Workflow
When working on new features or themes:
1.  Check the `.references/redmine` to understand core logic.
2.  Use the `redmine-theme-developer` skill for styling best practices.
3.  Test changes against the live environment (usually available via the local dev server).

## Reference Paths
- **Core Stylesheets:** `.references/redmine/app/assets/stylesheets/application.css`
- **Default Themes:** `.references/redmine/app/assets/themes/`

