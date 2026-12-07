---
name: implement-to-pr
description: "Use as the default end-to-end workflow whenever the user asks to implement, add, fix, or refactor something in a Git repository and the request is a development task that should end in a pull request, including terse requests like \"mainから切って実装してPR作って\", \"実装してPRまで\", \"対応してPR出して\", or any feature/bug-fix request without an explicit instruction to stop earlier. Chains: fresh branch from the latest base branch, tiered-implementation (strongest model plans and reviews, one-tier-lower model codes), commit-and-push, and a ready-for-review PR via create-review-pr, without waiting for CI. Does not apply to read-only investigation, reviews, or when the user says not to commit, push, or open a PR."
---

# Implement to PR

Standing workflow for development requests. The user usually states only the task (and maybe "PR作成して"); this skill supplies the rest by default so it does not need to be spelled out each time.

## Defaults (apply unless the user overrides)

| Step | Default |
| --- | --- |
| Branch | Create a new branch from the **latest** remote base branch (`origin/<default>`), not from the current local state |
| Implementation | Use `tiered-implementation`: current model designs and reviews, one-tier-lower model (e.g. Opus → Sonnet) implements via subagent |
| Commit / push | `commit-and-push` rules (scoped commit, normal push) |
| PR | Ready-for-review (non-draft) PR via `create-review-pr` |
| CI | **Do not watch or wait for CI.** Report pending checks once and finish |

Explicit user instructions win (e.g. "draft PR", "CIも見て", "サブエージェントは使わないで", "mainではなくdevelopから"). If the user says to monitor CI or fix failures, hand off to `fix-ci` or `prepare-pr-for-merge` afterward.

## Workflow

### 1. Branch from the latest base

```bash
git status --short --branch
git remote -v
gh repo view --json defaultBranchRef -q .defaultBranchRef.name
git fetch origin <base>
git switch -c <type>/<short-kebab-summary> origin/<base>
```

- Base = user-specified branch, else the repository default branch.
- If the working tree has uncommitted changes, do not discard or auto-stash them. Switching with `git switch -c ... origin/<base>` carries compatible changes; if it refuses, stop and ask.
- If already on a feature branch that clearly belongs to this task (user said "この続きで"), stay on it and merge the latest base via `sync-with-base` instead of creating a new branch.
- Follow the repo's branch naming convention if documented; otherwise `feat/`, `fix/`, `refactor/` etc.

### 2. Understand the task fully before delegating

Restate the user's request as concrete requirements, including implied ones. Read the relevant code. When a short request hides a design choice (e.g. "切り捨てをなくす" → what replaces truncation: pagination, streaming, a continuation cursor?), decide using repo evidence and sensible defaults; ask only if the choice is genuinely the user's and cannot be inferred.

### 3. Implement via `tiered-implementation`

Follow that skill: write the concrete plan with the current model, delegate coding to a one-tier-lower subagent (Agent tool with `model: "sonnet"` when running on Opus), then review the diff against the plan. If the session is already on the lowest tier, or the change is tiny/high-risk, follow that skill's direct-implementation rules and say so in the report.

Tell the implementer not to commit or push; this skill does that after review.

### 4. Validate, commit, push

Run the project's lint/type-check/test commands. Then follow `commit-and-push`: scoped commit with the repo's message convention, normal push with upstream (`git push -u origin HEAD`), never force.

### 5. Open the PR

Follow `create-review-pr`: inspect the full diff, write the title and body from the real diff and validation results, create a non-draft PR against the base. Check for an existing open PR on the branch first.

### 6. Finish without watching CI

After creating the PR, run `gh pr checks` once only to report the initial state. Do not poll, sleep, or loop on CI.

Final report (brief): PR URL, base, what changed, local validation results, whether implementation was delegated (and to which model), and that CI was not monitored.
