---
name: skill-creator
description: Provides guidance for creating effective skills. Use this when you need to design, implement, or refine an agentic skill.
---

# Skill Creator

This skill provides guidance for creating effective skills.

## Core Principles

### Concise is Key
Only add context Claude doesn't already have. Prefer concise examples over verbose explanations.

### Anatomy of a Skill
```text
skill-name/
├── SKILL.md (required)
│   ├── YAML frontmatter metadata (required)
│   └── Markdown instructions (required)
└── Bundled Resources (optional)
    ├── scripts/
    ├── references/
    └── assets/
```

## Skill Creation Process

1. **Understand**: Use concrete examples of how the skill will be used.
2. **Plan**: Identify reusable resources (scripts, references, assets).
3. **Initialize**: Create directory and SKILL.md.
4. **Edit**: Implement resources and write SKILL.md using imperative form.
5. **Package**: Validate and package the skill.

## Progressive Disclosure
Keep SKILL.md under 500 lines. Move details to `references/` and link them.
- **Pattern**: High-level guide with references to specialized docs.
