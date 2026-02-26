---
name: opencode-agent-creator
description: Create new agents, build custom agents, configure opencode agents, make an agent for opencode, or generate an agent definition. Guides the user interactively through all options and generates a validated Markdown file.
---

# OpenCode Agent Creator

This skill helps you create custom OpenCode agents by conducting an interactive interview to gather requirements, generating a correct Markdown (`.md`) agent configuration file, and validating it.

## Process Overview

1. **Discovery**: Discover available models, MCP servers, and existing agents.
2. **Interview**: Ask the user about their desired agent configuration.
3. **Generation**: Create the Markdown file containing YAML frontmatter and a system prompt.
4. **Validation**: Check that the generated file is syntactically correct and respects OpenCode agent schema rules.
5. **Summary**: Output the path and instructions for how to use the newly created agent.

Always output an agent configuration as a Markdown file with YAML frontmatter. NEVER output JSON.

---

## Phase 1: Discover Live Environment

Before beginning the interview, execute the discovery script to understand the current OpenCode environment:

```bash
uv run scripts/validate_agent.py --discover
```
*(If `uv` is not available, you can fall back to `python scripts/validate_agent.py --discover` but ensure dependencies like PyYAML are handled or rely on the script's graceful handling).*

Review the JSON output. It will contain arrays for `models`, `mcps`, and `agents`. Keep this context in mind to offer smart choices during the interview.

---

## Phase 2: Interactive Interview

Use the `question` tool to ask the user these questions logically. You can group related questions.

1. **Destination**:
   - Workspace (Project specific): `.opencode/agents/`
   - Global: `~/.config/opencode/agents/`
2. **Agent Name**: What should the agent be called? (This becomes the filename, e.g., `my-agent`). Must be a valid identifier.
3. **Description**: (Required) A brief summary (1-1024 chars). Essential for subagent triggering.
4. **Mode**: Should this be a `primary` agent (user interacts via Tab), `subagent` (invoked automatically or via @), or `all`?
5. **Model**: Which model should it use? Show them a few common options from the discovery step, plus an option to "Skip (use global default)".
6. **System Prompt**: Do they want to provide the instructions inline, or use a file reference like `{file:./prompts/my-prompt.txt}`? Ask for the actual prompt text.
7. **Temperature & Top P**: (Optional) Ask if they want to override randomness (0.0 - 1.0). Explain ranges. Or skip.
8. **Max Steps**: (Optional) Set a limit on the number of agentic iterations? Or skip.
9. **Tools**: Ask which tools should be enabled or disabled.
   - Built-in: `bash`, `edit`, `write`, `read`, `grep`, `glob`, `list`, `patch`, `skill`, `todowrite`, `todoread`, `webfetch`, `websearch`, `question`, `lsp`
   - Mention they can use wildcards for MCP servers (e.g. `sentry_*`).
   - "Skip" means inheriting global defaults.
10. **Permissions**: Ask if they want to override permissions for specific tools (`allow`, `ask`, `deny`).
    - Specifically ask about `bash`: Do they want granular permissions? (e.g. `"*": "ask"`, `"git *": "allow"`). Remember last-rule-wins.
    - Mention `task` permissions (which subagents it can invoke) and `skill` permissions.
    - "Skip" means inheriting global defaults.
11. **Hidden / Color / Extras**:
    - For subagents: Hide from `@` menu?
    - UI Color: hex or theme color (`primary`, `accent`, etc.)
    - Any provider-specific options to pass-through? (e.g., `reasoningEffort`)

---

## Phase 3: File Generation

Construct the Markdown file content. Use YAML frontmatter inside `---` blocks.
The system prompt (if inline) goes into the Markdown body beneath the frontmatter.

Example generated content:
```markdown
---
description: Code review without edits
mode: subagent
model: anthropic/claude-sonnet-4-20250514
temperature: 0.1
tools:
  write: false
  edit: false
permission:
  bash:
    "*": ask
    "git diff": allow
  webfetch: deny
---
You are in code review mode. Focus on:
- Code quality and best practices
- Potential bugs and edge cases
- Performance implications
- Security considerations
Provide constructive feedback without making direct changes.
```

Show a preview of the file to the user and confirm before using the `Write` tool to save it to the specified destination. (Construct absolute paths!).

---

## Phase 4: Validation

After writing the file, use the validation script:

```bash
uv run scripts/validate_agent.py <absolute-path-to-markdown-file>
```

If the validation reports `FAIL`, show the specific errors to the user and offer to fix them interactively (e.g. by editing the file).

---

## Phase 5: Post-Creation Summary

Once the agent is created and validated:
- Show the full absolute path of the created file.
- Explain how to use it:
  - If `primary` or `all`: Press `Tab` to cycle primary agents in the UI.
  - If `subagent` or `all`: Type `@agentname` in the chat to invoke it.
- Offer to create another agent or exit.

---

## Reference Material

If you need deeper understanding of all available fields and patterns, read the bundled schema reference at:
`references/agent-schema.md`