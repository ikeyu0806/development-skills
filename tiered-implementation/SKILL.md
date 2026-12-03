---
name: tiered-implementation
description: "Use when asked to implement, build, add, fix, or refactor code where the work spans several files or needs a test-and-fix loop. The current (strongest) model designs a concrete plan and reviews the result, while the mechanical coding is delegated to a cheaper, one-tier-lower model subagent when the environment supports per-subagent model selection; otherwise the same plan-implement-review flow runs in the current session. Saves tokens without letting the cheaper model make design decisions. Does not apply to read-only investigation, reviews, or trivial one-file edits."
---

# Tiered Implementation

Split implementation work by judgment level: the current session's model (ideally the latest high-capability model, e.g. Opus) owns design and review; a one-tier-lower model (e.g. Sonnet) does the token-heavy coding and test loop. The goal is lower token usage with no loss of result quality.

The main session's model is chosen when the agent starts; this skill cannot change it. It works with whatever model the session runs on and delegates one tier down.

## 1. Decide Whether to Delegate

Delegate only when it is likely to save tokens. A subagent starts without this conversation's context and re-reads files, so delegation costs a handoff.

Delegate when **all** apply:

- The environment offers a subagent/task tool that accepts a model choice (for example Claude Code's Agent tool with `model: "sonnet"`). If unsure whether one exists, treat it as unavailable.
- A model one tier lower than the current one exists (Opus → Sonnet, Sonnet → Haiku). If the current model is already the lowest tier, do not delegate.
- The change touches roughly 3 or more files, **or** is expected to need a repeated test/build/fix loop, **or** produces a large amount of new code.

Implement directly in the current session when:

- The change is small (a few lines, or a single file with an obvious edit).
- The work is mostly design judgment, exploratory, or the requirements are still unclear.
- The task is security-sensitive, a data migration, or otherwise high-risk where a mistake is expensive.
- The user explicitly asks the current model to do it, or says not to use subagents.

Without delegation, still follow steps 2 and 4: plan first, then review the diff against the plan.

## 2. Design (Current Model)

1. Load applicable project rules first (use the `project-local-rules` skill when available, plus `AGENTS.md` / `CLAUDE.md`).
2. Read the relevant code and resolve design questions here. Ask the user only for decisions that are genuinely theirs.
3. Write an implementation plan concrete enough that the implementer makes **no design decisions**:
   - Goal and non-goals.
   - Files to create or change, with what changes in each.
   - Interfaces: function/method signatures, types, schema or API shapes, and names to use.
   - Existing code or patterns to follow (with file paths), and things to avoid.
   - Validation: the exact test, lint, type-check, and build commands, and new test cases to add.
   - Done criteria the reviewer can check.

## 3. Delegate Implementation (Lower-Tier Model)

Start one implementer subagent with the lower-tier model. Its prompt must be self-contained, since it does not see this conversation:

- Repository path and current branch.
- The full plan from step 2.
- Rules:
  - Follow the plan exactly. Do not change interfaces, add dependencies, or touch files outside the plan.
  - If the plan is ambiguous, wrong, or blocked, **stop and report** the question instead of deciding.
  - Run the plan's validation commands and fix failures caused by its own changes.
  - Do not commit, push, or change Git history; the reviewer does that.
- Report format: files changed, validation commands run with pass/fail, and any deviations or open questions.

Use one implementer per task. Split into several only when parts are truly independent and touch separate files.

## 4. Review (Current Model)

Review cheaply: inspect `git status`, `git diff`, and the implementer's validation output rather than re-reading whole files.

- Check the diff against the plan and done criteria: scope, interfaces, edge cases, error handling, tests, and project rules. Apply the `review-anti-patterns` lens for non-trivial changes.
- Re-run the key validation command yourself when the report is unclear or a failure was claimed fixed.
- If the implementer stopped with a question, answer it (or update the plan) and resume it once.
- If issues are found, send one round of specific fixes back to the implementer. If problems remain after that, or the fix is small, fix it directly in the current session. Do not loop repeatedly.

## 5. Finish

- Follow the `commit-and-push` workflow when it applies (validation, scoped commit, normal push) unless the user said otherwise.
- Report briefly: what changed, validation results, and whether implementation was delegated (and to which model) or done directly, with the reason.
