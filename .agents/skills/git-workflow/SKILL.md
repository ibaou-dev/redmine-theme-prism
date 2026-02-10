---
name: git-workflow
description: Manages Git workflow, enforces Conventional Commits, and ensures a CONTRIBUTING.md exists. Use this for managing commits, branching, and project contributing policies.
---

# Git Workflow Manager

This skill manages the project's version control operations, enforcing branching strategies and **Conventional Commits** standards.

## Initialization & Setup

If `CONTRIBUTING.md` is missing from the project root, this skill MUST offer to create one from the available templates:
1. **Generic Pattern**: Standard feature-branching workflow.
2. **EPPS Pattern**: Multi-version Git Flow for parallel releases.

Read the selected template from `templates/` and write it to `CONTRIBUTING.md` before proceeding.

## Conventional Commit Standards

All commits MUST follow the [Conventional Commits](references/conventional-commits.md) specification.

### Commit Instructions
1. **Analyze**: Determine the `type` and `scope` based on changes.
2. **Verify**: Ensure code adheres to the project's standards.
3. **Commit**: `git commit -m "<type>(<scope>): <description>"`
   - Use `!` for breaking changes.
   - Use the body for complex explanations.

## Branching & PR Workflow

Refer to the project's `CONTRIBUTING.md` for specific branching rules:
- **Feature Branches**: Typically `feature/` or `feat/`.
- **Hotfixes**: Typically `hotfix/`.
- **PR Targets**: Always target the appropriate base branch as defined in the policy.

## References
- [Conventional Commits Specification](references/conventional-commits.md)
- [Generic Template](templates/generic-contributing.md)
- [EPPS Template](templates/epps-contributing.md)
