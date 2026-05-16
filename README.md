# Claude Plan Skills

Two Codex skills for a reviewed planning and implementation workflow:

- `claude-plan`: coordinates a planning-only loop where Claude Opus drafts an implementation plan and Codex reviews it for P0-P2 issues until the plan is clean.
- `implement-reviewed-plan`: implements a final reviewed plan against the live repository while re-verifying every assumption against the current code.

## Install

From this repository:

```bash
mkdir -p ~/.codex/skills
cp -R skills/claude-plan ~/.codex/skills/
cp -R skills/implement-reviewed-plan ~/.codex/skills/
```

Or install only one skill:

```bash
cp -R skills/claude-plan ~/.codex/skills/
```

Restart Codex after installing so the skills are discovered.

## Skills

### claude-plan

Use this when you want Codex to coordinate a Claude-authored implementation plan before any code changes happen. It enforces an explicit approval checkpoint before Claude is invoked, asks Claude Opus to draft the plan from scratch, and loops Codex review feedback back into Claude until no P0-P2 planning issues remain.

This skill expects a local Claude Code CLI and the helper script described in the skill body when available.

### implement-reviewed-plan

Use this after you have a final reviewed implementation plan. Codex treats the plan as guidance, verifies it against the live repository, adapts minor factual drift, stops on major contradictions, implements scoped changes, and reports validation honestly.

## Typical Workflow

1. Ask Codex to use `claude-plan` for a planning pass.
2. Approve the Codex planning context before Claude is invoked.
3. Review the final clean Claude/Codex plan.
4. Ask Codex to use `implement-reviewed-plan` with that final plan.

## Repository Layout

```text
skills/
  claude-plan/
    SKILL.md
  implement-reviewed-plan/
    SKILL.md
README.md
```
