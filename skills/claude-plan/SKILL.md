---
name: claude-plan
description: Use when the user asks Codex to coordinate a Claude-authored implementation plan; mentions claude-plan, Claude plan review, Plan Mode with Claude, P0/P1/P2 review loops, or wants a final plan ready for implementation after Claude has planned and Codex has reviewed it.
metadata:
  short-description: Create Claude plans with Codex review
---

# Claude Plan

Use this skill to coordinate a planning-only loop between Codex and the local Claude Code CLI.
Claude Code must run in plan mode. The first implementation plan created by Claude and the final plan presented to the user must come from Opus. Revision passes default to Opus at lower effort; Sonnet revisions are allowed only when the user explicitly opts in or sets `CLAUDE_PLAN_REVISE_MODEL=sonnet`.

The goal is to produce an implementation-ready plan, not to edit code. Do not start implementation while this skill is active unless the user explicitly approves the final plan and asks you to proceed.

## Workflow

1. Draft Codex planning context from the user request and available repo context. This may include Codex's rough plan, but it is background context only, not a draft for Claude to revise.
2. Present the Codex planning context to the user and ask for explicit acceptance before involving Claude.
3. If the user accepts, ask Claude Code to build an implementation plan from scratch using the supplied context, and to separately identify any P0-P2 issues it sees in Codex's background plan or assumptions.
4. Review Claude's output from Codex's perspective.
5. Send Codex's findings back to Claude and ask for a revision.
6. Repeat until there are no unresolved P0, P1, or P2 planning issues, or until the helper reaches `CLAUDE_PLAN_MAX_ITERATIONS` (default 4).
7. Present Claude Opus's final revised plan, clearly marked as ready to implement. Codex may add only a short framing note; the implementation plan, validation plan, and residual risks must come from the final Opus output, not from a Codex rewrite.

Do not proceed from step 2 to step 3 on implied consent. The user must clearly approve sending the Codex planning context to Claude with language such as "accepted", "approved", "go ahead", "proceed", or equivalent.

## Severity Rules

- P0: The plan is unsafe, impossible, destructive, or likely to fail the user's core goal.
- P1: The plan misses required behavior, key constraints, validation, data migration, security/privacy concerns, or a major dependency.
- P2: The plan is implementable but has meaningful ambiguity, sequencing risk, test gaps, edge-case gaps, or avoidable complexity.
- P3 and notes may remain if they are explicitly non-blocking.

Stop the loop only when both conditions are true:

- Claude's latest plan starts with `STATUS: CLEAN` and has no P0-P2 issues.
- Codex's review of that plan finds no P0-P2 issues.

## Calling Claude

First verify that `claude` exists with:

```bash
command -v claude
```

Prefer the bundled helper:

```bash
./scripts/claude_plan_loop.sh review < context.md
./scripts/claude_plan_loop.sh revise < iteration.md
```

The helper creates one continuous Claude session per plan loop: `review` starts a fresh session for the current workspace and stores its id under `${TMPDIR:-/tmp}/claude-plan-sessions`; every later `revise` resumes that same session. Use `reset` only when intentionally abandoning a loop. Tool calling remains enabled, but the helper blocks expensive plan-mode machinery (`Agent`, mutating file tools, `ExitPlanMode`) and keeps recurring rules in the system prompt. Keep review/revision passes close together when practical so the resumed session stays cache-warm.

The helper contains the exact Claude flags and login recovery. If Claude reports `Not logged in`, rerun the helper with the required escalation; the script will start `claude auth login --claudeai` if needed. If the helper is unavailable, inspect `scripts/claude_plan_loop.sh` for the current flag set instead of retyping it here.

## Review Prompt Shape

For the first Claude pass, include:

- The user's original request.
- Codex's planning context, including any rough Codex plan or assumptions clearly labeled as background context, not a draft to revise.
- Important repo facts or constraints Codex discovered.
- A request for Claude Opus to create the implementation plan from scratch using the supplied context.
- A request for P0-P2 findings about Codex's background plan, assumptions, or missing context.

For revision passes, include:

- Claude's latest plan.
- Codex's findings.
- A request to revise until no P0-P2 issues remain.

Ask Claude to return:

```markdown
STATUS: CLEAN | STATUS: BLOCKED

## Blocking Findings
- P0/P1/P2 findings, or "None"

## Implementation Plan
1. ...

## Validation Plan
- ...

## Residual Risks
- ...
```

## Final Output

When the loop is clean, present Claude Opus's final plan, not a Codex-authored replacement:

- A short note that the Claude/Codex review loop found no remaining P0-P2 issues.
- The final implementation plan from Opus.
- The validation plan from Opus.
- Any P3 or residual non-blocking risks from Opus.

Render the final plan as normal Markdown in the assistant response. Do not wrap Claude's final plan in a fenced code block, blockquote, raw transcript dump, or "Claude said:" wrapper. Preserve Claude's section headings and bullets as rendered Markdown.

Do not include raw Claude transcripts unless the user asks for them.
