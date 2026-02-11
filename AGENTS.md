# Agent Instructions

This project uses **bd** (beads) for issue tracking. Run `bd onboard` to get started.

## Quick Reference

```bash
bd ready              # Find available work
bd show <id>          # View issue details
bd update <id> --status in_progress  # Claim work
bd close <id>         # Complete work
bd sync               # Sync with git
```

## Landing the Plane (Session Completion)

**When ending a work session**, you MUST complete ALL steps below. Work is NOT complete until `git push` succeeds.

**MANDATORY WORKFLOW:**

1. **File issues for remaining work** - Create issues for anything that needs follow-up
2. **Run quality gates** (if code changed) - Tests, linters, builds
3. **Update issue status** - Close finished work, update in-progress items
4. **PUSH TO REMOTE** - This is MANDATORY:
   ```bash
   git pull --rebase
   bd sync
   git push
   git status  # MUST show "up to date with origin"
   ```
5. **Clean up** - Clear stashes, prune remote branches
6. **Verify** - All changes committed AND pushed
7. **Hand off** - Provide context for next session

**CRITICAL RULES:**
- Work is NOT complete until `git push` succeeds
- NEVER stop before pushing - that leaves work stranded locally
- NEVER say "ready to push when you are" - YOU must push
- If push fails, resolve and retry until it succeeds

## Development Log & Notes (RedJira Theme)

**Current Status:**
- Theme `redjira` is active.
- Layout structure (Sidebar, Header, Content) is technically implemented but visually poor ("looks like shit").
- Reference screenshots are in `.screenshots/jira` (real JIRA) and `.screenshots/redjira` (our current state).

**Known Issues & Workflows:**
1.  **Docker Restart Required:** Any change to `application.css` currently requires `docker compose restart redmine` to take effect due to asset caching/pipeline in the production image.
    *   *Workaround:* Edit, Restart, Wait ~30s, Run Playwright.
2.  **Visual Quality:** The sidebar is raw. It needs proper iconography, spacing, and hierarchy to match JIRA.
3.  **Permissions:** Watch out for file ownership. Docker runs as root/redmine(999), host is ibaou(1000). Use `sudo chown` or `chmod` if edits fail.

**Next Steps:**
- Visually polish the sidebar (add icons, fix hover states).
- Fix the header look.
- Style the "New Issue" button to look like the JIRA "Create" button.
