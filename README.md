# AI Agent Skills

Personal, project-independent AI agent skills live in this repository. The repo is meant to be the editable source of truth; the installer scripts symlink skills into each agent's local skill directory so changes here are reflected immediately.

## Supported Agents

The link scripts currently support:

| Agent | Default skill directory |
| --- | --- |
| Codex | `${CODEX_HOME:-$HOME/.codex}/skills` |
| Claude Code | `${CLAUDE_HOME:-$HOME/.claude}/skills` |
| Cursor | `${CURSOR_HOME:-$HOME/.cursor}/skills-cursor` |

The scripts only add or remove skill directory symlinks. They do not edit Cursor manifests, Claude settings, Codex config, or any other agent-managed files.

## Install Skills

Preview the default install for every supported agent:

```bash
bash scripts/link-skills.sh --dry-run
```

`--agent all` is equivalent to the default and can be used when you want to make the scope explicit.

Link every direct child directory that contains `SKILL.md` into all supported agents:

```bash
bash scripts/link-skills.sh
```

Link into a specific agent:

```bash
bash scripts/link-skills.sh --agent codex
bash scripts/link-skills.sh --agent claude
bash scripts/link-skills.sh --agent cursor
```

Use a different home directory when needed:

```bash
bash scripts/link-skills.sh --agent all \
  --codex-home /path/to/.codex \
  --claude-home /path/to/.claude \
  --cursor-home /path/to/.cursor
```

If an existing symlink points somewhere else, replace only that symlink:

```bash
bash scripts/link-skills.sh --agent all --force
```

The script never overwrites real files or directories. If `<agent-skill-dir>/<skill-name>` already exists as a real directory, move or back it up manually before linking.

## Uninstall Skills

Preview removal from every supported agent:

```bash
bash scripts/unlink-skills.sh --agent all --dry-run
```

Remove symlinks created from this repository:

```bash
bash scripts/unlink-skills.sh --agent all
```

Remove from one agent only:

```bash
bash scripts/unlink-skills.sh --agent codex
bash scripts/unlink-skills.sh --agent claude
bash scripts/unlink-skills.sh --agent cursor
```

`unlink-skills.sh` only removes symlinks that point back to this repository. It skips real directories and symlinks owned by another location.

## Calling Skills

After linking, restart or refresh the target agent if the skill list does not update immediately.

Codex supports explicit `$skill-name` invocation:

```text
Use $mac-diagnostics to check this Mac's storage, CPU, memory, and network health.
```

For Claude Code, Cursor, and general cross-agent prompts, refer to the skill by name:

```text
Use the mac-diagnostics skill to diagnose this Mac's storage, CPU, memory, and network.
```

Japanese prompt samples:

```text
$commit-and-push を使って、この修正を検証後にcommit・pushまで進めて。別の指示がなければ作業完了ごとに実行して。
```

```text
$implement-to-pr を使って、最新のmainから切ってこの機能を実装し、PR作成まで進めて。CIは監視しなくていい。
```

```text
$tiered-implementation を使って、この機能を実装して。設計とレビューは今のモデルで行い、コーディングは一段下のモデルに任せて。
```

```text
$mac-diagnostics を使って、このMacのストレージ、CPU、メモリ、ネットワーク状態を診断して。
```

```text
mac-diagnostics skill を使って、このMacのストレージ、CPU、メモリ、ネットワーク状態を診断して。
```

```text
mac-diagnostics skill でネットワーク診断して。DNS、ルーティング、HTTP到達性を確認して。
```

```text
mac-diagnostics skill でGoogle Meetの音声が途切れる原因をWi-Fi、DFS、VPN/DNSプロキシの観点で診断して。
```

```text
mac-diagnostics skill で localhost:3000 が開かない原因を調べて。
```

```text
$docker-cleanup を使って、Dockerの不要なcontainer/image/volume/network/build cacheを掃除する前に候補を確認して。
```

```text
$gcp-hosting-debug を使って、Cloud Run、Load Balancer、Cloud Logging、Cloud SQL PostgreSQL の状態からGCP上のWebサービス障害を切り分けて。
```

```text
$local-web-service-debug を使って、Docker Compose のログ、ブラウザのコンソール/API失敗、PostgreSQL の状態からローカルWebサービスの不具合を切り分けて。
```

```text
$prepare-pr-for-merge を使って、現在のブランチのPRレビューコメントとGitHub Actionsの失敗を確認し、必要な修正をpushしてPRに返信して。
```

```text
$manage-coderabbit を使って、現在のブランチのPRに CodeRabbit の full review を依頼して。
```

```text
$fix-ci を使って、現在のPRのGitHub Actions失敗ログを確認し、原因を修正してローカル検証後に結果を報告して。
```

```text
$dev-update-radar を使って、Google Ads API、Meta API、Stripe API、Auth0、Codex、Claude Code、Ghostty、Chrome、macOS の最新アップデートと package.json への影響を確認して。
```

```text
$google-ads-api-dev を使って、テストアカウントに検索キャンペーンとad group、キーワードを作成して。実行前に customer.test_account を確認して。
```

```text
$google-ads-api-dev を使って、このNestJSプロジェクトの GoogleAdsService 経由でテストアカウントにキャンペーンをcreate/updateして結果を確認して。
```

```text
$sync-with-base を使って、現在のfeature branchに最新のorigin/mainを取り込み、conflictを解消してローカル検証して。
```

```text
$clean-local-branches を使って、open PRがないローカルブランチを確認して安全に整理して。
```

Claude Codeでは、同じSkillをslash commandとして直接呼び出せます。

```text
/sync-with-base main
```

```text
/create-review-pr --base main
```

You can also ask naturally when the skill description matches the task:

```text
Macのストレージ、CPU、メモリの状態を診断して。
ネットが遅い原因をDNS、ルーティング、HTTP到達性から切り分けて。
Google Meetの音声が途切れる原因をWi-FiとDNS/VPNの観点で見て。
localhost:3000 が開かない原因を見て。
Dockerの容量が増えてきたので、安全に掃除できるcontainer、image、volume、network、build cacheを確認して。
GCP上のCloud Runサービスで500が増えているので、ログとリビジョン、Load Balancer、Cloud SQLの観点で調査して。
Docker Composeで動くローカルWebサービスの500エラーを、appログ、ブラウザログ、PostgreSQLの状態から調べて。
GitHub PRのレビュー指摘と赤いCIを確認して、直せるものは修正してpushし、レビューコメントに返信して。
現在のブランチのPRに CodeRabbit の review/full review/pause/resume/autofix/resolve などのコマンドを gh で送って。
GitHub Actions の失敗内容を gh で調べて、直せるCI failureは修正して。
現在のfeature branchを最新のPR base branchに同期して、mergeまたはrebase conflictを解消して。
open PRがないローカルブランチを確認して、削除候補を安全に整理して。
普段使っているAPI、開発ツール、Chrome、macOS、npm依存関係のアップデートで対応が必要なものを調べて。
Google Adsのテストアカウントにキャンペーンを作って、GAQLで作成結果を確認して。本番アカウントには触らないで。
```

## Default Browser Preference in Codex

`chrome-browser-first` prefers the macOS Chrome app through its extension or browser connection for browser UI tasks, including tasks driven by other skills. If authentication or setup is needed, it asks the user first; the in-app browser is the fallback when Chrome remains unavailable.

To apply this preference across Codex chats, add the following to `${CODEX_HOME:-$HOME/.codex}/AGENTS.md` after linking the skill:

```markdown
## Browser preference

For browser UI tasks on macOS, including workflows from any skill, use the `chrome-browser-first` skill in your Codex home skills directory (normally `~/.codex/skills/chrome-browser-first/SKILL.md`). Prefer the user's Chrome app through its available extension or connection. If blocked, request needed authentication or setup and wait for the user's response before dependent work. Use the in-app browser when the user cannot complete setup, a retry after setup fails, or Chrome is unsupported in the environment. Do not treat silence as a reason to switch. Honor an explicit user choice of another browser or tab; keep using suitable APIs, CLIs, and connectors for operations they support.
```

The link scripts install skills only; they do not edit global instructions. [OpenAI's AGENTS.md guide](https://learn.chatgpt.com/docs/agent-configuration/agents-md) explains how global guidance is loaded. Start a new chat or restart Codex if the updated instructions or skill list have not loaded.

## Available Skills

- `chrome-browser-first`: Prefer the macOS Chrome app for browser UI tasks; request authentication or setup before falling back to the in-app browser.
- `commit-and-push`: Finish changes in Git-managed projects with relevant validation, a scoped commit, and a normal push by default. Explicit user instructions override this preference; read-only work and unrelated changes are excluded.
- `tiered-implementation`: Design implementation plans and review diffs with the current (strongest) model, and delegate the token-heavy coding and test loop to a one-tier-lower model subagent (e.g. Opus → Sonnet) when the agent supports per-subagent model selection and the change is large enough to benefit; otherwise runs the same plan-implement-review flow in the current session.
- `implement-to-pr`: Default end-to-end flow for development requests: branch from the latest base, run `tiered-implementation`, commit and push, and open a ready-for-review PR without watching CI. Explicit user instructions override each default.
- `mac-diagnostics`: Diagnose Mac health, Wi-Fi, and network issues with read-only snapshots, including repeated current-vs-Google DNS comparisons to detect suspected DNS path failures without changing settings.
- `docker-cleanup`: Inspect Docker disk usage and safely plan or run cleanup for unused containers, images, volumes, networks, system prune, builder/buildx cache, and Docker Compose resources.
- `gcp-hosting-debug`: Debug GCP-hosted web services with read-only Cloud Run, HTTP(S) Load Balancer, Cloud Logging, Cloud SQL PostgreSQL, OAuth/OIDC/Auth0, TLS, and custom domain diagnostics.
- `local-web-service-debug`: Debug local Docker Compose web services with read-only Compose logs, browser/Playwright console and network signals, HTTP probes, and bounded PostgreSQL/MySQL diagnostics.
- `prepare-pr-for-merge`: Handle GitHub PR review feedback and failing CI: inspect comments and CI logs, fix actionable issues, validate locally, push, reply on the PR, and verify merge readiness.
- `manage-coderabbit`: Send CodeRabbit commands to the current GitHub PR, choosing PR comments or PR body placement safely for review, full review, pause/resume, autofix, resolve, configuration, ignore, and summary placeholders.
- `fix-ci`: Diagnose and fix failing CI: inspect PR checks and run logs, identify the root cause, apply scoped code or workflow fixes, validate locally, push when requested, and report updated status.
- `create-review-pr`: Create a non-draft GitHub PR from the current branch with an accurate title and description, local validation, and a final ready-for-review state check.
- `sync-with-base`: Update the current feature branch from the latest explicit, PR, or remote-default base branch; choose merge or rebase from repository policy, resolve conflicts semantically, validate the integrated result, and automatically push a safe fast-forward update to its configured upstream.
- `clean-local-branches`: Safely identify local branches with no open GitHub pull request, then delete confirmed candidates without force-deleting unmerged branches or touching the default branch and active worktrees.
- `dev-update-radar`: Collect current official update information for Google Ads API, Meta APIs, Stripe API, Auth0, Codex, Claude Code, Ghostty, Chrome, macOS, and npm projects, then classify breaking changes, deprecations, security fixes, migration deadlines, and package.json impact.
- `google-ads-api-dev`: Develop and exercise Google Ads API features against a TEST account during local development — OAuth2 token minting, GAQL search, and create/update mutate via REST, or through the target project's own runtime (NestJS/TypeScript, Python, etc.) when it already integrates the API. Enforces a `customer.test_account` guardrail before any mutate.
