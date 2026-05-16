---
name: implement-reviewed-plan
description: Implement a final reviewed implementation plan against the live repository while treating the plan as guidance, not guaranteed truth. Use when the user asks Codex to execute a reviewed plan, final Opus/Claude plan, Claude/Codex-clean plan, handoff plan, fresh-context implementation, or asks for a reusable prompt/skill for implementing plans with repo verification, scoped edits, and honest validation reporting.
metadata:
  short-description: Implement reviewed plans against live repo truth
---

# Implement Reviewed Plan

Use this skill to implement a reviewed plan without treating it as infallible. The plan is guidance; the live repository is the source of truth.

## Required Input

The user should provide the final reviewed plan inline, ideally after:

```markdown
---
## Plan

<plan goes here>
```

If the plan is missing, ask for it. If the user references a local plan file, read that file before acting.

## Workflow

1. Before editing, verify every file path, function name, command, dependency, and behavioral assumption mentioned in the plan against the live repo.
2. Compare the plan with the current repo:
   - For factual drift, such as renamed files, moved functions, or version bumps, adapt minimally and note the adaptation under deviations.
   - For structural contradictions, such as missing modules, a fundamentally different architecture, or a plan that no longer matches the repo's shape, stop and report instead of improvising.
3. Sketch the minimum set of files likely to change before editing.
4. If the work spans more than about five distinct edits, track it with TodoWrite and complete items one at a time.
5. Implement the plan using surrounding code conventions. When ambiguity remains, choose the option most consistent with nearby code. Leave a one-line TODO only when both options are reasonable and the choice is reversible.
6. Run validation from the plan, plus the repo's standard typecheck, build, and test commands if they exist. Check likely sources such as `package.json`, `Makefile`, `justfile`, and `README`.
7. Report validation honestly. Do not hide failures or work around them just to produce a clean result.

In a same-session handoff, you may already have repo context. Still re-verify factual claims before editing because plans go stale quickly, but do not re-explore the whole tree without a reason.

If you stop mid-implementation, leave changes uncommitted, list which workflow steps completed, and clearly mark the report as partial.

## Scope Discipline

Do not:

- Reformat unrelated files.
- Bump dependencies beyond what the change requires.
- Run repo-wide code generation unless the plan requires it.
- Modify lockfiles beyond what dependency changes require.
- Delete files the plan does not name.
- Run destructive git operations.
- Commit, push, open PRs, amend, or rebase unless the user asks.
- Invent new abstractions when a local pattern already fits.
- Start dev servers, watchers, or other long-running processes unless the plan's validation explicitly requires them; prefer one-shot commands.

## Validation Reporting

Report each validation command as one of:

- `pass`
- `fail`
- `skipped`, with the reason

Example: `typecheck (npm run typecheck): pass`.

If a command fails because of local environment setup, say that plainly and include the relevant error summary.

If a command requires missing environment variables or secrets, mark it skipped with the missing variable name. Do not invent values.

## Final Response

Write the summary as the final assistant message. Do not create `SUMMARY.md` or similar files unless the user explicitly asks.

Use these sections:

- **Changed:** files touched and why.
- **Validation:** each command run and its result.
- **Deviations:** where implementation diverged from the plan and why.
- **Discovered:** callsites, edge cases, or follow-ups the plan did not anticipate; flag them but do not fix unless trivially in scope.

Keep the final response concise and concrete.
