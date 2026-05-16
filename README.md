# Claude Plan Skills

Two Codex skills for plan-first development: review the plan with Claude Opus, then implement against the live repository.

## Why This Exists

Coding agents are good at moving quickly, which is useful right up until they start implementing before the plan is sound. `claude-plan` creates a planning-only loop: Claude Opus drafts an implementation plan, Codex reviews it for P0-P2 issues, and the loop repeats until the plan is clean. No code is written during that planning pass.

`implement-reviewed-plan` handles the other half of the problem: even a good plan can go stale. It tells Codex to treat the live repository as the source of truth, adapt minor factual drift, stop on major contradictions, and report validation honestly. Together, the two skills help avoid rushed PRs and plans that compile in prose but not in code.

## What's Inside

[`claude-plan`](skills/claude-plan/SKILL.md) coordinates a Claude-authored implementation plan before any code changes happen. It enforces an explicit approval checkpoint before Claude is invoked, asks Claude Opus to draft the plan from scratch, and loops Codex review feedback back into Claude until no P0-P2 planning issues remain. The skill includes [`scripts/claude_plan_loop.sh`](skills/claude-plan/scripts/claude_plan_loop.sh), a helper for Claude CLI plan-mode session bookkeeping, login recovery, and iteration limits.

[`implement-reviewed-plan`](skills/implement-reviewed-plan/SKILL.md) implements a final reviewed plan against the current repository. Codex treats the plan as guidance, verifies it against live files and commands, adapts minor drift, stops on structural contradictions, and reports validation command results plainly.

## Prerequisites

- Node.js and npm, for `npx skills`.
- Codex with skill support. Restart your Codex session after installing so new skills are discovered.
- Claude Code CLI (`claude`) authenticated with Claude.ai, required only for `claude-plan`. `implement-reviewed-plan` does not require Claude.

## Install With `npx skills`

Install both skills globally for Codex:

```bash
npx skills add sergei-gaponik/claude-plan -g -a codex
```

Install only one skill:

```bash
npx skills add sergei-gaponik/claude-plan -g -a codex --skill claude-plan
npx skills add sergei-gaponik/claude-plan -g -a codex --skill implement-reviewed-plan
```

Preview the skills in this repository without installing:

```bash
npx skills add sergei-gaponik/claude-plan --list
```

List installed skills:

```bash
npx skills list
```

If the helper script is not executable after installation, fix its mode:

```bash
chmod +x ~/.codex/skills/claude-plan/scripts/claude_plan_loop.sh
```

## Manual Install

If you do not want to use `npx skills`, copy the skill directories directly:

```bash
mkdir -p ~/.codex/skills
cp -R skills/claude-plan ~/.codex/skills/
cp -R skills/implement-reviewed-plan ~/.codex/skills/
```

This is equivalent for Codex. Restart your Codex session after installing.

## Verify Install

```bash
npx skills list
ls ~/.codex/skills/claude-plan/SKILL.md
ls -l ~/.codex/skills/claude-plan/scripts/claude_plan_loop.sh
ls ~/.codex/skills/implement-reviewed-plan/SKILL.md
```

Success means both skill names appear in the list, both `SKILL.md` files exist, and the helper script is present and executable.

## Usage

Typical workflow:

1. Ask Codex to use `claude-plan` for a planning pass.
2. Approve the Codex planning context before Claude is invoked.
3. Review the final clean Claude/Codex plan.
4. Ask Codex to use `implement-reviewed-plan` with that final plan.

Example prompts:

```text
Use claude-plan to create an implementation plan for adding OAuth login.
```

```text
Use implement-reviewed-plan to implement this final reviewed plan:

---
## Plan

<paste the plan here>
```

## Updating

Re-run the install command to update from GitHub:

```bash
npx skills update -g claude-plan implement-reviewed-plan
```

For manual installs, pull the repository and copy the skill directories again.

## Uninstall

Using `npx skills`:

```bash
npx skills remove -g claude-plan implement-reviewed-plan
```

Manual fallback:

```bash
rm -rf ~/.codex/skills/claude-plan ~/.codex/skills/implement-reviewed-plan
```

## Repository Layout

```text
skills/
  claude-plan/
    SKILL.md
    scripts/
      claude_plan_loop.sh
  implement-reviewed-plan/
    SKILL.md
README.md
```
