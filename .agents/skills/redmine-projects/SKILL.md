---
name: redmine-projects
description: This skill is used when users mention "project list", "project information", "check versions", "milestones", "search projects", "project list", "show projects", "version info", etc. Provides Redmine project management functionality.
version: 1.0.0
---

# Redmine Project Management Skill

Queries and manages Redmine project information.

## Overview

This skill automatically activates Redmine project management features. Supports project lists, detailed information, and version/milestone queries.

## Trigger Conditions

Activates for the following requests:

### Project Query
- "project list", "show projects"
- "what projects exist?", "search projects"
- "list projects", "show all projects"

### Project Details
- "project information", "project details"
- "project settings", "check trackers"
- "project details", "project info"

### Versions/Milestones
- "version list", "check milestones"
- "release schedule", "sprint list"
- "versions", "milestones", "releases"

## Tools Used

### redmine_list_projects
Queries all projects list.

**Key Parameters:**
- `limit`: Maximum results (default 25)
- `offset`: Paging offset

**Examples:**
```
"show project list" → limit: 100
"first 10 projects" → limit: 10
```

### redmine_get_project
Queries detailed information for a specific project.

**Key Parameters:**
- `id`: Project ID or identifier (required)
- `include`: Additional information array
  - `trackers`: Available trackers
  - `issue_categories`: Issue categories
  - `enabled_modules`: Enabled modules
  - `time_entry_activities`: Time entry activity types

**Examples:**
```
"sensor-agent project info" → id: "sensor-agent"
"check project trackers" → include: ["trackers"]
```

### redmine_get_project_versions
Queries the version/milestone list for a project.

**Key Parameters:**
- `project_id`: Project ID or identifier (required)

**Examples:**
```
"sensor-agent version list" → project_id: "sensor-agent"
"next release schedule" → confirm project_id then query
```

## Workflow Guide

### Finding Projects
1. Query entire list with `redmine_list_projects`
2. Confirm desired project by name or identifier
3. If needed, query details with `redmine_get_project`

### Project Confirmation Before Issue Creation
1. When user hasn't specified a project
2. Show list with `redmine_list_projects`
3. Request user to select project

### Version/Milestone Confirmation
1. Confirm project ID
2. Query version list with `redmine_get_project_versions`
3. Display versions by status (open, locked, closed)
