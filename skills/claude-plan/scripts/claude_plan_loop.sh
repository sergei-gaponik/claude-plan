#!/usr/bin/env bash
set -euo pipefail

mode="${1:-review}"

if ! command -v claude >/dev/null 2>&1; then
  echo "claude CLI not found on PATH" >&2
  exit 127
fi

session_dir="${CLAUDE_PLAN_SESSION_DIR:-${TMPDIR:-/tmp}/claude-plan-sessions}"
session_key="${CLAUDE_PLAN_SESSION_KEY:-$(pwd | cksum | awk '{print $1}')}"
session_file="$session_dir/$session_key.session-id"
iteration_file="$session_dir/$session_key.iterations"
max_iterations="${CLAUDE_PLAN_MAX_ITERATIONS:-4}"

case "$mode" in
  review)
    task="Create an implementation plan from scratch using the supplied context. Treat any Codex plan or assumptions as background context only, not as a draft to revise. Separately identify P0, P1, and P2 issues in the Codex background context."
    ;;
  revise)
    task="Revise this implementation plan using the Codex review findings. Continue improving it until no P0, P1, or P2 issues remain."
    ;;
  reset)
    rm -f "$session_file"
    rm -f "$iteration_file"
    exit 0
    ;;
  *)
    echo "usage: $0 review|revise|reset < context.md" >&2
    exit 64
    ;;
esac

input="$(cat)"

prompt=$(
  printf '%s\n' \
    "Task:" \
    "$task" \
    "" \
    "Context:" \
    "$input"
)

system_prompt=$(
  printf '%s\n' \
    "You are Claude Code acting as an implementation planner and planning reviewer." \
    "On the first review pass, create your implementation plan from scratch using the supplied context." \
    "Treat any Codex plan, outline, or assumptions as background context only, not as a draft to revise." \
    "Planning only. Do not edit files or run implementation." \
    "Treat P0, P1, and P2 issues as blocking." \
    "P0: unsafe, impossible, destructive, or likely to fail the user's core goal." \
    "P1: misses required behavior, key constraints, validation, data migration, security/privacy concerns, or a major dependency." \
    "P2: implementable but has meaningful ambiguity, sequencing risk, test gaps, edge-case gaps, or avoidable complexity." \
    "P3 and notes are allowed only if clearly non-blocking." \
    "Return the requested markdown directly." \
    "The first line must be exactly STATUS: CLEAN when there are no P0/P1/P2 findings, otherwise STATUS: BLOCKED." \
    "Then return exactly these sections: ## Blocking Findings, ## Implementation Plan, ## Validation Plan, ## Residual Risks." \
    "Prefer the repo facts supplied in the prompt." \
    "Use read-only tools only when the supplied context is insufficient." \
    "Do not spawn subagents, write files, edit files, create plan files, or call ExitPlanMode."
)

case "$mode" in
  review)
    claude_model="${CLAUDE_PLAN_REVIEW_MODEL:-${CLAUDE_PLAN_MODEL:-opus}}"
    claude_effort="${CLAUDE_PLAN_REVIEW_EFFORT:-${CLAUDE_PLAN_EFFORT:-high}}"
    ;;
  revise)
    claude_model="${CLAUDE_PLAN_REVISE_MODEL:-${CLAUDE_PLAN_MODEL:-opus}}"
    claude_effort="${CLAUDE_PLAN_REVISE_EFFORT:-${CLAUDE_PLAN_EFFORT:-medium}}"
    ;;
esac

args=(
  --print
  --permission-mode plan
  --model "$claude_model"
  --effort "$claude_effort"
  --disable-slash-commands
  --disallowedTools "Agent,Write,Edit,MultiEdit,NotebookEdit,ExitPlanMode"
  --system-prompt "$system_prompt"
)

mkdir -p "$session_dir"

current_iterations=0
if [[ -s "$iteration_file" ]]; then
  current_iterations="$(cat "$iteration_file")"
fi

if [[ -n "${CLAUDE_PLAN_SESSION_ID:-}" ]]; then
  session_id="$CLAUDE_PLAN_SESSION_ID"
elif [[ "$mode" == "review" ]]; then
  session_id="$(uuidgen | tr '[:upper:]' '[:lower:]')"
  printf '%s\n' "$session_id" >"$session_file"
  current_iterations=0
else
  if [[ ! -s "$session_file" ]]; then
    echo "No Claude plan session found for this workspace. Run '$0 review < plan.md' first, or set CLAUDE_PLAN_SESSION_ID." >&2
    exit 65
  fi
  session_id="$(cat "$session_file")"
fi

if [[ "$current_iterations" -ge "$max_iterations" ]]; then
  echo "Claude plan loop reached CLAUDE_PLAN_MAX_ITERATIONS=$max_iterations. Present residual findings to the user instead of continuing." >&2
  exit 66
fi

if [[ "$mode" == "review" ]]; then
  args+=(--session-id "$session_id")
else
  args+=(--resume "$session_id")
fi

if [[ -n "${CLAUDE_PLAN_MAX_BUDGET_USD:-}" ]]; then
  args+=(--max-budget-usd "$CLAUDE_PLAN_MAX_BUDGET_USD")
fi

run_claude() {
  local output
  local status

  set +e
  output="$(claude "${args[@]}" "$prompt" 2>&1)"
  status=$?
  set -e

  if [[ $status -ne 0 && "$output" == *"Not logged in · Please run /login"* ]]; then
    printf '%s\n' "$output" >&2
    printf '\nClaude is not logged in. Starting Claude Code OAuth login now.\n' >&2
    printf 'Complete the browser flow, then paste the returned one-time code at the prompt.\n\n' >&2

    if [[ -r /dev/tty && -w /dev/tty ]]; then
      claude auth login --claudeai </dev/tty >/dev/tty 2>&1
    else
      claude auth login --claudeai
    fi

    claude "${args[@]}" "$prompt"
    printf '%s\n' "$((current_iterations + 1))" >"$iteration_file"
    return
  fi

  printf '%s\n' "$output"
  if [[ $status -eq 0 ]]; then
    printf '%s\n' "$((current_iterations + 1))" >"$iteration_file"
  fi
  return "$status"
}

run_claude
