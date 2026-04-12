# Changelog — redmine_pipeline_tracker

All notable changes to this plugin are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

---

## [0.2.0] — 2026-04-12

Initial public release.

> _Bumped from internal 0.1.0 to 0.2.0 to reflect the complete soft-link
> topology resolution milestone (Phases 1–4) shipped in this version._

### Added

#### Deployment Topology Registry
- **Master Definitions** — admin-managed lookup tables for `ProductType`,
  `ComponentType`, and `EnvironmentType` (e.g. "SaaS Platform", "Backend API", "UAT").
- **Tenant Topology** — named deployment topology owned by a product type, containing
  a set of `TenantComponents` and `TenantEnvironments`.
- **Deployment Matrix** — cross-product grid of `(component × environment)` cells,
  each optionally carrying a `pipeline_name` for CI/CD system identification.
- **Deployment Dependencies** — directed dependency edges between matrix cells,
  enabling ordered promotion gates (e.g. UAT must succeed before PROD can proceed).
- Admin UI at `Administration → Pipeline Registry` with tabbed views:
  - **Master Definitions** — CRUD for product/component/environment types.
  - **Topology Builder** — per-topology matrix grid with last-deployment status,
    age, and build link in every cell.

#### Project Integration
- **Project Topology Link** (1 project → 1 topology) configured per project from
  *Project Settings → Pipeline Registry*.
- **Project Component Ownership** — maps one or more project Redmine projects as
  owners of specific topology components. Used for automatic subtask fan-out.
- Project menu item and project module permission: `view_cicd_builds`,
  `view_cicd_deployments`, `manage_cicd_link`.

#### Webhook API
- `POST /cicd/builds` — receive build events from any CI/CD system (Jenkins,
  GitLab CI, GitHub Actions, Drone, etc.).
  - Idempotent: `find_or_initialize_by(project, build_number)`.
  - Links one or more Redmine issues via `issue_ids[]`.
  - Auto-resolves git hash to a Redmine changeset (best-effort).
  - Soft-links to topology component via `component_name`.
- `POST /cicd/deployments` — receive deployment events.
  - Build lookup by `build_id` OR `(git_hash + build_number)`.
  - Soft-links to topology environment and deployment matrix cell.
  - Optional `deployment_issue_id` records which Redmine deployment-request
    issue triggered the deployment.

#### Soft-Link Topology Resolution
- `SoftLinkResolver` service resolves inbound plain-text webhook fields to
  typed FK references against the topology registry — at webhook time, never as
  a requirement for saving.
- Component resolution: case-insensitive name match; auto-detect when the project
  owns exactly one registered component.
- Environment + matrix resolution: case-insensitive `specific_name` match within
  the project's topology; cross-referenced to the `(component × environment)` matrix cell.
- Unresolvable payloads always succeed — FKs are left `NULL`, data is never rejected.

#### Issue Tab UI
- **CI/CD Builds tab** — paginated table on issue detail pages showing build number
  (linked to CI system), status badge, resolved component name, branch, git hash
  (linked to Redmine changeset), and date.
- **CI/CD Deployments tab** — paginated table showing environment (with topology
  type sub-label), status badge with "✓ resolved" indicator, component name, build
  number, requesting issue link, date, and job URL.
- Status badges use semantic CSS classes: `cicd-badge-success`, `cicd-badge-failed`,
  `cicd-badge-running`, `cicd-badge-neutral`.

#### Deployment Tracker Issues
- Global plugin setting: select which Redmine trackers create "deployment issues".
- Hook on new/edit issue save: when a deployment tracker issue is saved with a
  target environment and component selection, subtasks are automatically created
  per owning project component.

#### Developer Tooling
- `scripts/fake-cicd-events.sh` — end-to-end smoke-test script that fires a full
  build + UAT deploy + PROD deploy sequence against a running Redmine instance.
  Auto-fetches API key from the running container.
- `make test-plugin` — runs the full plugin test suite (5 files, ~55 tests) inside
  the dev container with correct `RAILS_ENV=test` isolation.

#### Test Suite
- `test/test_helper.rb` — self-contained helper; bypasses Redmine's `test_helper`
  (which requires `mocha`) and safely disables `maintain_test_schema` and parallel
  workers to work inside a resource-constrained dev container.
- `test/unit/cicd_build_test.rb` — 10 tests: validations, associations,
  `topology_resolved?` helper.
- `test/unit/cicd_deployment_test.rb` — 15 tests: all optional FK associations,
  uniqueness per build, `matrix_resolved?`, full soft-linked row.
- `test/unit/cicd_builds_issue_test.rb` — 7 tests: HABTM issue linking, duplicate
  prevention, cascade delete.
- `test/unit/services/soft_link_resolver_test.rb` — 15 tests: all resolver branches
  (no topology, case-insensitive match, auto-detect, unknown name, environment
  resolution with/without matrix cell).
- `test/functional/cicd_api_controller_test.rb` — 18 integration tests: both API
  actions, error paths, idempotency, component resolution variants, issue linking,
  build lookup strategies, full topology resolution for UAT and PROD.

---

## [Unreleased]

_Nothing yet._
