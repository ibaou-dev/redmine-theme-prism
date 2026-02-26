# OpenCode Agent Schema Reference

This document outlines the valid YAML frontmatter properties for configuring an OpenCode agent using a Markdown file (`.md`).

## Core Options

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `description` | string | **Yes** | A brief description (1-1024 chars) of what the agent does and when to use it. This is the primary mechanism for subagent selection. |
| `mode` | string | No | Mode of the agent: `primary` (cycle via Tab), `subagent` (invoked by @ or other agents), or `all` (default). |
| `model` | string | No | The LLM to use, in the format `provider/model` (e.g., `anthropic/claude-sonnet-4-20250514`). If omitted, uses global default. |
| `temperature` | number | No | Randomness of responses (0.0 to 1.0). 0.0-0.2 for analytical tasks, 0.6-1.0 for creative tasks. |
| `top_p` | number | No | Alternative to temperature for controlling randomness (0.0 to 1.0). |
| `steps` | number | No | Maximum number of agentic iterations before being forced to respond with text only. |
| `hidden` | boolean | No | If `true`, hides the subagent from the `@` autocomplete menu. Defaults to `false`. |
| `color` | string | No | Visual appearance in the UI. Accepts hex (e.g. `#FF5733`) or theme (`primary`, `secondary`, `accent`, `success`, `warning`, `error`, `info`). |
| `disable` | boolean | No | If `true`, disables the agent entirely. Defaults to `false`. |
| `prompt` | string | No | Override the system prompt from a file reference, e.g. `{file:./prompts/build.txt}`. Alternatively, omit this and put the prompt in the Markdown body. |

## Tools configuration

The `tools` field enables or disables specific tools. If a tool is not specified, it inherits the global configuration (most default to enabled).

**Built-in tools:** `bash`, `edit`, `write`, `read`, `grep`, `glob`, `list`, `patch`, `skill`, `todowrite`, `todoread`, `webfetch`, `websearch`, `question`, `lsp`

```yaml
tools:
  bash: true
  write: false
  # You can use wildcards to disable an entire MCP server's tools
  mymcpserver_*: false
```

## Permissions configuration

The `permission` field controls whether allowed tools can run automatically (`"allow"`), prompt for approval (`"ask"`), or be blocked (`"deny"`).

### Simple format
```yaml
permission:
  edit: "deny"
  bash: "ask"
  webfetch: "allow"
```

### Granular / Object format
For tools that take parameters (like `bash`, `edit`), you can specify rules by pattern. Rules are evaluated in order, **last matching rule wins**.

```yaml
permission:
  bash:
    "*": "ask"          # Ask by default
    "git *": "allow"    # Allow git commands
    "rm *": "deny"      # Deny rm commands
    "git push *": "ask" # Specifically ask for push
```

### Special Permissions

- `task`: Controls which subagents this agent can invoke. Uses glob patterns.
  ```yaml
  permission:
    task:
      "*": "deny"
      "orchestrator-*": "allow"
  ```
- `skill`: Controls which skills this agent can load.
  ```yaml
  permission:
    skill:
      "*": "allow"
      "internal-*": "deny"
  ```
- `external_directory`: Controls access to paths outside the current working directory.
  ```yaml
  permission:
    external_directory:
      "~/projects/personal/**": "allow"
  ```

## Pass-through / Provider-specific Options

Any options not recognized by OpenCode are passed directly to the model provider.
For example, for OpenAI reasoning models:

```yaml
reasoningEffort: "high"
textVerbosity: "low"
```