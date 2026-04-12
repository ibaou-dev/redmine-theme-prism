# redmine_pipeline_tracker

> A Redmine plugin that connects CI/CD builds and deployments with Redmine issues through a structured **Deployment Topology Registry**.

![Redmine](https://img.shields.io/badge/Redmine-5.0%2B-red)
![Version](https://img.shields.io/badge/version-0.1.0-blue)
![License](https://img.shields.io/badge/license-GPL--2.0-green)

---

## Table of Contents

1. [Overview](#overview)
2. [Features](#features)
3. [Architecture](#architecture)
4. [Data Model](#data-model)
5. [Installation](#installation)
6. [Setup Walkthrough](#setup-walkthrough)
7. [Webhook API](#webhook-api)
8. [Soft-Link Resolution](#soft-link-resolution)
9. [Issue Tab UI](#issue-tab-ui)
10. [Topology Builder UI](#topology-builder-ui)
11. [Deployment Tracker Issues](#deployment-tracker-issues)
12. [Permissions](#permissions)
13. [Developer Tooling](#developer-tooling)
14. [Test Suite](#test-suite)
15. [License](#license)

---

## Overview

`redmine_pipeline_tracker` bridges the gap between your CI/CD pipelines and your Redmine project management. It accepts webhook events from any CI/CD system (Jenkins, GitLab CI, GitHub Actions, Drone, etc.) and links them to Redmine issues, projects, and a shared **topology registry** that models your organisation's deployment landscape.

The topology registry is a structured catalogue of _what_ gets deployed _where_: it defines products, the components that make them up, the environments they deploy to, and a configuration matrix for each `(component × environment)` combination. Projects are then linked to this registry so that every build and deployment event can be automatically classified, without ever requiring CI/CD pipelines to know anything about Redmine's internal IDs.

### Design Philosophy

- **Webhooks always succeed.** Topology resolution is a best-effort enrichment step. If a component name doesn't match or a project has no topology configured, the build/deployment record is still saved — foreign keys are simply left `NULL`. CI/CD pipelines are never blocked by Redmine configuration gaps.
- **Plain-text in, structured out.** Pipelines send human-readable names (`component_name: "api"`, `environment_name: "UAT"`). The plugin resolves these to typed registry references at ingest time.
- **Zero pipeline coupling.** Pipelines post JSON to two stable endpoints. They require no knowledge of topology IDs, project IDs (identifier strings accepted), or Redmine internals.

---

## Features

| Feature | Description |
|---|---|
| Topology Registry | Admin-managed catalogue of products, components, environments, and deployment matrices |
| Project Linking | Link a project to a topology and declare which components it owns |
| Build ingestion | `POST /cicd/builds` — create/update build records from any CI/CD system |
| Deployment ingestion | `POST /cicd/deployments` — create/update deployment records, linked to builds |
| Soft-link resolution | Automatic FK enrichment from plain-text webhook fields against the registry |
| Issue tabs | Paginated build and deployment history on every Redmine issue page |
| Topology matrix UI | Admin grid showing last deployment status per `(component × environment)` cell |
| Deployment tracker issues | Auto-generate per-component subtasks from a deployment-request issue |
| Changeset linking | Best-effort git hash → Redmine changeset resolution |
| Issue linking | Associate multiple Redmine issues with a single build |

---

## Architecture

```mermaid
flowchart TD
    subgraph CI["CI/CD System (Jenkins / GitLab / GitHub Actions / Drone)"]
        B[Build pipeline]
        D[Deploy pipeline]
    end

    subgraph API["Redmine Plugin — Webhook API"]
        CB["POST /cicd/builds"]
        CD["POST /cicd/deployments"]
        SLR["SoftLinkResolver\n(service)"]
    end

    subgraph DB["Plugin Data"]
        BLD["CicdBuild\n(project, build_number, status,\ngit_hash, branch, build_url,\ncicd_tenant_component_id?)"]
        DEP["CicdDeployment\n(build, environment_name, status,\ncicd_tenant_environment_id?,\ncicd_deployment_matrix_id?,\ncicd_issue_id?)"]
        LINK["cicd_builds_issues\n(build ↔ issue HABTM)"]
    end

    subgraph REG["Topology Registry"]
        TOP["CicdTenantTopology"]
        COMP["CicdTenantComponent"]
        ENV["CicdTenantEnvironment"]
        MAT["CicdDeploymentMatrix\n(component × environment)"]
        PTLINK["CicdProjectTopologyLink\n(project → topology)"]
        PCOMP["CicdProjectComponent\n(project → component)"]
    end

    subgraph UI["Redmine UI"]
        ITAB["Issue detail page\n(Builds tab + Deployments tab)"]
        TBUILDER["Admin Topology Builder\nmatrix grid"]
    end

    B -->|"POST /cicd/builds\n{project_id, build_number, status,\ngit_hash, component_name, issue_ids[]}"| CB
    D -->|"POST /cicd/deployments\n{build_id, environment_name,\nstatus, deployment_issue_id}"| CD

    CB --> SLR
    CD --> SLR

    SLR -->|"resolve_component()\nlookup by name or auto-detect"| COMP
    SLR -->|"resolve_environment_and_matrix()\nlookup env + cell"| MAT

    CB --> BLD
    CD --> DEP
    BLD --> LINK

    PTLINK --> TOP
    PCOMP --> COMP
    TOP --> COMP
    TOP --> ENV
    COMP --> MAT
    ENV --> MAT

    BLD --> ITAB
    DEP --> ITAB
    MAT --> TBUILDER
    DEP --> TBUILDER
```

---

## Data Model

### Registry (admin-managed, shared across projects)

```mermaid
erDiagram
    CicdProductType {
        int id
        string name
    }
    CicdComponentType {
        int id
        string name
    }
    CicdEnvironmentType {
        int id
        string name
    }
    CicdTenantTopology {
        int id
        string name
        int cicd_product_type_id
    }
    CicdTenantComponent {
        int id
        string name
        int cicd_tenant_topology_id
        int cicd_component_type_id
    }
    CicdTenantEnvironment {
        int id
        string specific_name
        int cicd_tenant_topology_id
        int cicd_environment_type_id
    }
    CicdDeploymentMatrix {
        int id
        int cicd_tenant_component_id
        int cicd_tenant_environment_id
        string pipeline_name
    }

    CicdProductType    ||--o{ CicdTenantTopology    : "typed by"
    CicdComponentType  ||--o{ CicdTenantComponent   : "typed by"
    CicdEnvironmentType ||--o{ CicdTenantEnvironment : "typed by"
    CicdTenantTopology ||--o{ CicdTenantComponent   : has
    CicdTenantTopology ||--o{ CicdTenantEnvironment : has
    CicdTenantComponent ||--o{ CicdDeploymentMatrix  : "row in"
    CicdTenantEnvironment ||--o{ CicdDeploymentMatrix : "col in"
```

### Project Linking

```mermaid
erDiagram
    Project {
        int id
        string identifier
    }
    CicdProjectTopologyLink {
        int id
        int project_id
        int cicd_tenant_topology_id
    }
    CicdProjectComponent {
        int id
        int project_id
        int cicd_tenant_component_id
    }
    CicdTenantTopology { int id }
    CicdTenantComponent { int id }

    Project ||--o| CicdProjectTopologyLink  : "linked to"
    Project ||--o{ CicdProjectComponent     : "owns"
    CicdProjectTopologyLink }o--|| CicdTenantTopology  : references
    CicdProjectComponent    }o--|| CicdTenantComponent : references
```

### Build & Deployment Events

```mermaid
erDiagram
    CicdBuild {
        int id
        int project_id
        string build_number
        string status
        string git_hash
        string branch
        string build_url
        int changeset_id
        int cicd_tenant_component_id "nullable — soft link"
    }
    CicdDeployment {
        int id
        int build_id
        string environment_name
        string status
        string job_url
        int cicd_tenant_environment_id  "nullable — soft link"
        int cicd_deployment_matrix_id   "nullable — soft link"
        int cicd_issue_id               "nullable — deployment request"
    }
    Issue {
        int id
        string subject
    }
    cicd_builds_issues {
        int cicd_build_id
        int issue_id
    }

    CicdBuild ||--o{ CicdDeployment    : produces
    CicdBuild }o--o{ Issue             : "linked via"
    cicd_builds_issues }|--|| CicdBuild : join
    cicd_builds_issues }|--|| Issue     : join
    CicdDeployment }o--o| Issue         : "requested by"
```

---

## Installation

```bash
cd /path/to/redmine
git clone https://github.com/ibaou-dev/redmine_pipeline_tracker plugins/redmine_pipeline_tracker
bundle exec rake redmine:plugins:migrate RAILS_ENV=production
# Restart Redmine (Puma / Passenger / etc.)
```

> **Development (worktree):** this plugin ships inside the `redmine-development` monorepo.
> Use `make migrate` from the worktree directory to apply migrations inside the Docker dev container.

---

## Setup Walkthrough

### Step 1 — Plugin Settings

Go to **Administration → Plugins → Redmine Pipeline Tracker → Configure**.

Select the Redmine **tracker(s)** whose issues should be treated as _deployment-request_ issues (e.g. a "Deploy" tracker). When such an issue is saved with a target environment, the plugin auto-generates per-component subtasks.

---

### Step 2 — Master Definitions

Go to **Administration → Pipeline Registry → Master Definitions**.

Create the reusable building blocks:

| Table | Example values |
|---|---|
| Product Types | `SaaS Platform`, `On-Premise Suite` |
| Component Types | `Backend API`, `Frontend`, `Worker`, `Database` |
| Environment Types | `Development`, `UAT`, `Staging`, `Production` |

---

### Step 3 — Topology Builder

Go to **Administration → Pipeline Registry → Topology Builder → New Tenant Topology**.

1. Create a topology (e.g. `ACME Corp — Production Cluster`) linked to a Product Type.
2. Add **Components** (e.g. `api`, `web`, `worker`) — each linked to a Component Type.
3. Add **Environments** (e.g. `UAT`, `PROD`) — each with a specific name and Environment Type.
4. Click **+ Config** in each matrix cell to create a `DeploymentMatrix` entry and optionally set a `pipeline_name` (the CI/CD pipeline identifier for that cell).

The matrix grid gives an at-a-glance view of every `(component × environment)` combination and its last deployment status.

---

### Step 4 — Project Setup

Go to **Project Settings → Pipeline Registry** for each project.

1. **Link** the project to a topology.
2. **Register** which component(s) the project owns (used for deployment subtask fan-out).

---

### Step 5 — Configure CI/CD Pipelines

Point your pipelines at two endpoints:

```
POST https://your-redmine.example.com/cicd/builds
POST https://your-redmine.example.com/cicd/deployments
```

Authenticate with a Redmine API key in the `X-Redmine-API-Key` header.

---

## Webhook API

### Authentication

All requests require a valid Redmine API key:

```http
X-Redmine-API-Key: <your-api-key>
Content-Type: application/json
```

API access must be enabled for the user in **My Account → API access key**.

---

### `POST /cicd/builds`

Creates or updates a build record. Idempotent on `(project_id, build_number)`.

**Required fields:** `project_id`, `build_number`, `status`

#### Minimal payload

```json
{
  "project_id":   "ecookbook",
  "build_number": "1234",
  "status":       "running"
}
```

#### Full payload

```json
{
  "project_id":     "ecookbook",
  "build_number":   "1234",
  "status":         "success",
  "git_hash":       "a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2",
  "branch":         "main",
  "build_url":      "https://jenkins.example.com/job/api-build/1234",
  "component_name": "api",
  "issue_ids":      [42, 43]
}
```

| Field | Type | Required | Description |
|---|---|---|---|
| `project_id` | string or int | yes | Redmine project identifier or numeric ID |
| `build_number` | string | yes | CI system's build/run number |
| `status` | string | yes | `running`, `success`, `failed`, `error` |
| `git_hash` | string | no | Full or short commit SHA |
| `branch` | string | no | Source branch name |
| `build_url` | string | no | URL to the build in the CI system |
| `component_name` | string | no | Component name for topology resolution (case-insensitive) |
| `issue_ids` | array of int | no | Redmine issue IDs to link to this build |

#### Response

```json
{ "id": 99, "status": "success" }
```

Status `200 OK` (new record or update). `422` if required fields are missing.

---

### `POST /cicd/deployments`

Creates or updates a deployment record, linked to an existing build.
Idempotent on `(build_id, environment_name)`.

Build lookup accepts either:
- `build_id` — the Redmine build record ID returned by `/cicd/builds`, or
- `git_hash` + `build_number` — for pipelines that don't persist the build ID.

**Required fields:** `environment_name`, `status`, plus build lookup fields.

#### Payload — using build_id

```json
{
  "build_id":            99,
  "environment_name":    "UAT",
  "status":              "running",
  "job_url":             "https://jenkins.example.com/job/api-deploy-uat/5",
  "deployment_issue_id": 42
}
```

#### Payload — using git_hash + build_number

```json
{
  "git_hash":         "a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2",
  "build_number":     "1234",
  "environment_name": "PROD",
  "status":           "success"
}
```

| Field | Type | Required | Description |
|---|---|---|---|
| `build_id` | int | one of | Redmine build record ID |
| `git_hash` | string | one of | Commit SHA (combined with `build_number`) |
| `build_number` | string | one of | Build number (combined with `git_hash`) |
| `environment_name` | string | yes | Environment name for topology resolution (case-insensitive) |
| `status` | string | yes | `running`, `success`, `failed`, `error`, `deployed` |
| `job_url` | string | no | URL to the deploy job in the CI system |
| `deployment_issue_id` | int | no | Redmine issue ID that requested this deployment |

#### Response

```json
{ "id": 77, "status": "success" }
```

---

### Jenkins Pipeline Example

```groovy
pipeline {
  agent any
  environment {
    REDMINE_URL    = 'https://redmine.example.com'
    REDMINE_APIKEY = credentials('redmine-api-key')
    PROJECT_ID     = 'my-project'
    COMPONENT      = 'api'
  }
  stages {
    stage('Build') {
      steps {
        script {
          def resp = httpRequest(
            url:         "${REDMINE_URL}/cicd/builds",
            httpMode:    'POST',
            contentType: 'APPLICATION_JSON',
            customHeaders: [[name: 'X-Redmine-API-Key', value: REDMINE_APIKEY]],
            requestBody: groovy.json.JsonOutput.toJson([
              project_id:     PROJECT_ID,
              build_number:   env.BUILD_NUMBER,
              status:         'running',
              git_hash:       env.GIT_COMMIT,
              branch:         env.BRANCH_NAME,
              build_url:      env.BUILD_URL,
              component_name: COMPONENT,
              issue_ids:      [params.ISSUE_ID?.toInteger()].findAll()
            ])
          )
          env.REDMINE_BUILD_ID = readJSON(text: resp.content).id
        }
        sh 'make build'
        script {
          httpRequest(
            url:         "${REDMINE_URL}/cicd/builds",
            httpMode:    'POST',
            contentType: 'APPLICATION_JSON',
            customHeaders: [[name: 'X-Redmine-API-Key', value: REDMINE_APIKEY]],
            requestBody: groovy.json.JsonOutput.toJson([
              project_id:   PROJECT_ID,
              build_number: env.BUILD_NUMBER,
              status:       currentBuild.result == 'SUCCESS' ? 'success' : 'failed'
            ])
          )
        }
      }
    }
    stage('Deploy UAT') {
      steps {
        script {
          httpRequest(
            url:         "${REDMINE_URL}/cicd/deployments",
            httpMode:    'POST',
            contentType: 'APPLICATION_JSON',
            customHeaders: [[name: 'X-Redmine-API-Key', value: REDMINE_APIKEY]],
            requestBody: groovy.json.JsonOutput.toJson([
              build_id:         env.REDMINE_BUILD_ID.toInteger(),
              environment_name: 'UAT',
              status:           'running',
              job_url:          env.BUILD_URL
            ])
          )
          sh 'make deploy-uat'
          httpRequest(
            url:         "${REDMINE_URL}/cicd/deployments",
            httpMode:    'POST',
            contentType: 'APPLICATION_JSON',
            customHeaders: [[name: 'X-Redmine-API-Key', value: REDMINE_APIKEY]],
            requestBody: groovy.json.JsonOutput.toJson([
              build_id:         env.REDMINE_BUILD_ID.toInteger(),
              environment_name: 'UAT',
              status:           'success'
            ])
          )
        }
      }
    }
  }
}
```

---

## Soft-Link Resolution

The plugin resolves inbound plain-text names to typed FK references against the
topology registry. Resolution is performed by the `SoftLinkResolver` service at
webhook ingest time.

```mermaid
flowchart TD
    A["POST /cicd/builds\ncomponent_name: 'api'"] --> B{Project has\ntopology link?}
    B -- No --> C["cicd_tenant_component_id = NULL\nBuild saved ✓"]
    B -- Yes --> D{component_name\nprovided?}
    D -- No --> E{Exactly 1 component\nregistered for project?}
    E -- No --> C
    E -- Yes --> F["Auto-detect:\nuse that component"]
    D -- Yes --> G["Case-insensitive name match\nwithin project's components"]
    G -- No match --> C
    G -- Match --> F
    F --> H["cicd_tenant_component_id = comp.id\nBuild saved ✓"]
```

```mermaid
flowchart TD
    A["POST /cicd/deployments\nenvironment_name: 'UAT'"] --> B{Build has resolved\ncomponent?}
    B -- No --> C["All FKs = NULL\nDeployment saved ✓"]
    B -- Yes --> D{Project has\ntopology link?}
    D -- No --> C
    D -- Yes --> E["Case-insensitive match\nof specific_name in topology"]
    E -- No match --> C
    E -- Match --> F["cicd_tenant_environment_id = env.id"]
    F --> G{Matrix cell exists for\ncomponent × environment?}
    G -- No --> H["cicd_deployment_matrix_id = NULL\nDeployment saved ✓ (partial)"]
    G -- Yes --> I["cicd_deployment_matrix_id = matrix.id\nDeployment saved ✓ (fully resolved)"]
```

### Resolution outcomes

| Scenario | `component_id` | `environment_id` | `matrix_id` |
|---|---|---|---|
| Project has no topology | ✗ null | ✗ null | ✗ null |
| Unknown component name | ✗ null | ✗ null | ✗ null |
| Component matched, unknown env | ✓ set | ✗ null | ✗ null |
| Component matched, env matched, no matrix cell | ✓ set | ✓ set | ✗ null |
| Fully resolved | ✓ set | ✓ set | ✓ set |

In every case the record is saved successfully — `NULL` FKs are never treated as errors.

---

## Issue Tab UI

Once a build or deployment is linked to a Redmine issue (via `issue_ids[]` on the
build, or transitively via the build's issue links), two new tabs appear on the
issue detail page.

### Builds Tab

Columns: **Build #** · **Status** · **Component** · **Branch** · **Commit** · **Date**

- Build # links to the CI system URL when `build_url` is set.
- Status shown as a colour-coded badge (`SUCCESS` / `FAILED` / `RUNNING` / etc.).
- Component shows the resolved topology component name, or `—` if unresolved.
- Commit links to the Redmine changeset when the git hash matches a repository revision.

### Deployments Tab

Columns: **Environment** · **Status** · **Component** · **Build #** · **Requested by** · **Date** · **Job**

- Environment shows the raw name in bold; if resolved, the environment type is shown below it in smaller text (e.g. `UAT` / `uat`).
- Status badge shows a `✓ resolved` sub-label when the deployment is fully linked to a matrix cell.
- Requested by links to the Redmine issue that triggered the deployment (via `deployment_issue_id`).

---

## Topology Builder UI

**Administration → Pipeline Registry → Topology Builder**

Displays each topology as a matrix grid:

```
             │  UAT (UAT env)           │  PROD (Production env)
─────────────┼──────────────────────────┼──────────────────────────
api          │  ✓ Mapped                │  ✓ Mapped
(Backend API)│  jenkins-api-deploy-uat  │  jenkins-api-deploy-prod
             │  Last deploy: SUCCESS    │  Last deploy: FAILED
             │  2 minutes ago           │  3 hours ago
             │  build #1234             │  build #1231
─────────────┼──────────────────────────┼──────────────────────────
web          │  ✓ Mapped                │  N/A
(Frontend)   │  Last deploy: RUNNING    │  [+ Config]
             │  just now                │
             │  build #5678             │
```

Each cell shows:
- **Mapped** / **N/A** — whether a `DeploymentMatrix` entry exists.
- `pipeline_name` — the CI pipeline name for that cell.
- Last deployment **status** (colour-coded), **age**, and **build link**.

---

## Deployment Tracker Issues

When a Redmine issue uses a tracker designated as a "deployment" tracker (configured in plugin settings), saving the issue triggers an automatic **subtask fan-out**:

For each component registered in the project's topology, a child issue is created on the owning project(s) with the same tracker, subject, and target environment — giving each owning team a trackable work item for their part of the deployment.

---

## Permissions

| Permission | Who needs it |
|---|---|
| `view_cicd_builds` | Anyone who should see the Builds tab on issues |
| `view_cicd_deployments` | Anyone who should see the Deployments tab on issues |
| `manage_cicd_link` | Project managers linking a project to a topology |

All three permissions are scoped to the `redmine_pipeline_tracker` project module, which must be enabled per project in **Project Settings → Modules**.

---

## Developer Tooling

### Fake events script

```bash
# Fire a full build + UAT deploy + PROD deploy sequence
./scripts/fake-cicd-events.sh

# Override defaults
REDMINE_URL=http://localhost:4030 \
PROJECT_ID=ecookbook \
COMPONENT_NAME=api \
ISSUE_ID=1 \
./scripts/fake-cicd-events.sh
```

The script auto-fetches the admin API key from the running Docker container.
It fires six events in sequence:
1. Build started (running)
2. Build succeeded
3. UAT deployment started
4. UAT deployment succeeded
5. PROD deployment started
6. PROD deployment succeeded

### Running the test suite

```bash
# From the worktree root
make test-plugin

# Or individually inside the container
docker compose exec redmine bash -c "
  cd /usr/src/redmine &&
  bundle exec ruby -Itest plugins/redmine_pipeline_tracker/test/unit/cicd_build_test.rb
"
```

---

## Test Suite

The plugin ships with ~55 tests across 5 files. The test helper is entirely
self-contained and does not depend on Redmine's test_helper (which requires the
`mocha` gem, not present in the production Gemfile).

| File | Count | Coverage |
|---|---|---|
| `test/unit/cicd_build_test.rb` | 10 | Validations, associations, `topology_resolved?` |
| `test/unit/cicd_deployment_test.rb` | 15 | All 4 optional FKs, uniqueness, `matrix_resolved?` |
| `test/unit/cicd_builds_issue_test.rb` | 7 | HABTM issue linking, duplicates, cascade delete |
| `test/unit/services/soft_link_resolver_test.rb` | 15 | All resolver branches (no topology, name match, auto-detect, env+matrix) |
| `test/functional/cicd_api_controller_test.rb` | 18 | Both API endpoints — happy paths, error paths, idempotency, full topology resolution |

---

## License

GNU General Public License v2.0 — see [LICENSE](LICENSE).

Copyright © 2026 ibaou
