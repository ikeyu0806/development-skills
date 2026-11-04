---
name: commit-and-push
description: "Use whenever implementing, fixing, refactoring, or editing tracked project content in a Git repository. Finish each completed task with relevant validation, a scoped git commit, and a normal git push by default unless the user instructs otherwise. Does not apply to read-only investigation, review without edits, or work outside Git."
---

# Commit and Push

The user's standing preference is to finish requested changes in Git-managed projects with a commit and push. Apply this workflow alongside the skill or instructions used to perform the actual work.

## Default Behavior

- Treat a request to change project files as authorization to commit the task's changes and push them normally. Do not ask a separate routine confirmation or stop with an offer to commit or push later.
- Commit at a coherent task boundary after implementation and validation, not after every file edit, tool call, or status question. Follow-up changes form another completed task and should also be committed and pushed.
- Explicit user instructions take precedence: for example, "do not commit", "commit only", "do not push yet", a requested branch, or a requested checkpoint. Respect the scope and duration of that override.
- Follow applicable repository instructions and branch policies. This preference does not bypass host approval controls, required checks, protected branches, or access restrictions.
- Read-only requests need no commit. If there is no task-related diff, do not create an empty commit or publish unrelated existing commits.

## Workflow

### 1. Establish the Starting State

Before editing, inspect the repository root, current branch, working tree, staged changes, remote configuration, and upstream when present:

```bash
git rev-parse --show-toplevel
git status --short --branch
git diff
git diff --cached
git branch --show-current
git remote -v
git rev-parse --abbrev-ref --symbolic-full-name '@{upstream}'
```

Record the starting HEAD and existing changes so they remain distinguishable from this task. Inspect applicable `AGENTS.md` and project workflow rules. Use the current branch unless the user or repository policy calls for another branch; follow the host's branch naming convention when creating one. Do not commit into an unrelated merge, rebase, cherry-pick, or revert in progress. Resolve detached HEAD or an unclear destination before publishing.

### 2. Complete and Validate the Work

Implement the requested scope, review the resulting diff, and run checks appropriate to the change and repository requirements. Fix task-related failures before committing and pushing. If required validation cannot pass or run, report the blocker and preserve the work; do not present it as validated or bypass checks unless the user has explicitly authorized that exception.

Keep unrelated staged, unstaged, and untracked changes intact. Stage only the task's paths or hunks. Do not blindly run `git add .` or `git add -A`, commit someone else's staged changes, or include secrets and local configuration. When changes share a file, isolate the task's hunks without discarding other edits; ask only if ownership cannot be established safely.

### 3. Commit the Task

Review the exact candidate commit diff, including any pre-existing index entries, and run `git diff --check` on the task's changes. Commit only that scope with a concise message following repository conventions. Preserve unrelated index entries; if needed, use a scoped commit or an isolated index rather than committing the whole index.

Use a new commit by default. Do not amend existing commits, reset, clean, or rewrite history merely to finish this workflow. Respect commit hooks and signing requirements; diagnose hook failures instead of bypassing them with `--no-verify`.

### 4. Push Normally

Resolve one destination from an explicit user instruction or the current branch's configured upstream. Without an upstream, use an unambiguous configured push remote (`branch.<name>.pushRemote` or `remote.pushDefault`), otherwise `origin` when it is the clear project push destination, otherwise the sole suitable remote. If multiple destinations remain plausible or no remote exists, retain the commit and report the exact missing information; do not invent a remote.

Refresh the destination branch's remote state and inspect the outgoing commit range. A push publishes every outgoing ancestor, so do not silently include unrelated pre-existing local commits. Continue when the range belongs to this task or is already authorized by the user; otherwise resolve that publication scope with the user.

Push only the intended branch with an explicit destination:

```bash
git push <remote> HEAD:refs/heads/<destination-branch>
```

For a new remote branch, use the current local branch name unless instructed otherwise, and add `--set-upstream`. Never use `--all`, `--mirror`, `--tags`, `--force`, or `--force-with-lease` under this default authorization.

If the push is rejected because the remote advanced, inspect the divergence and follow the established integration policy only when safe and within scope; validate any integrated changes before retrying. Never force-push or change the target to evade a rejection. For authentication, permission, protection, or unresolved integration failures, retain the local commit and report the blocker instead of repeating the same failing push.

### 5. Verify and Report

After a successful push, verify that the destination remote branch points to the committed HEAD and inspect the final working tree. If another writer advanced the destination, refresh it and verify that it contains the pushed commit before reporting success. Report the validation result, commit SHA, branch/destination, and push outcome concisely. Mention remaining unrelated changes or blockers when relevant. Never claim a successful push based only on creating a local commit.
