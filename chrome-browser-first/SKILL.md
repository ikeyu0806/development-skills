---
name: chrome-browser-first
description: Prefer the macOS Google Chrome app through an available browser extension or connection whenever a task or another skill needs browser UI interaction, including signed-in websites and interactive local web reproduction. Request needed authentication or setup before falling back to the in-app browser. Does not apply to API/CLI-only work, web search, or isolated automated browser test suites.
---

# Chrome Browser First

Use this preference alongside the skill that owns the task. It applies when browser UI interaction is needed; continue to prefer suitable connectors, APIs, and CLIs for operations they support. Honor an explicit user choice of another browser or a specifically identified tab.

## Use the Chrome App

1. Discover the available browser tools and read their current instructions. Select the installed macOS Google Chrome app through its supported extension or browser connection before opening an in-app browser.
2. Reuse the appropriate existing Chrome profile and relevant tab when possible, preserving the user's signed-in session. Use the task's account/domain or supplied tab to choose among profiles; ask only when the intended account remains ambiguous. Discover browser and tab IDs each session rather than persisting them in this skill.
3. Verify that the target tab can actually be read and operated. A detected extension or listed profile alone does not establish a working connection. Keep subsequent browser actions on that Chrome connection.

When `cua_repl` is available, follow its initialization and browser-selection rules. Its inventory can distinguish a Chrome extension connection from the in-app browser; use the documented Chrome entry point or discovered Chrome browser ID. Do not infer a particular API, extension name, or installation URL when the available tools do not provide it.

A fresh headless Chromium process or a new Playwright Chrome profile does not satisfy the preference for the user's Chrome app and existing session. Existing isolated automated test suites can continue to use their configured browser; diagnostic probes may supplement interactive evidence.

## Request Authentication or Setup

If Chrome cannot be used, identify the concrete blocker from the tool result or visible UI before choosing a fallback. Examples include a disconnected extension, a missing permission, a required app update, or a website sign-in.

- Ask the user for the smallest necessary action, such as opening Chrome, connecting or enabling the supported extension, allowing access to the target tab, updating the app named in the error, or completing sign-in/MFA in the correct profile. Give instructions supported by the tool, visible UI, or official documentation.
- Bundle related setup requests and explain what blocked the task. Let the user complete interactive authentication; do not ask them to paste passwords, session cookies, or tokens into chat.
- Wait for the user's answer before continuing work that depends on that setup. Continue independent work when possible. Silence or elapsed time does not establish that setup is impossible or authorize a fallback.
- After the user reports completion, retry the relevant connection or operation. Do not repeat the same failing action without new evidence or a changed setup.

## Fall Back When Chrome Remains Unavailable

Use the in-app browser only after the user says Chrome setup is impractical or declines it, a retry after setup still fails, or the available tools establish that this environment cannot support the Chrome connection. For a fixable authentication or setup problem, make the setup request first. A fresh session or missing skill listing alone is not evidence that Chrome is unsupported.

Explain the specific reason for switching and then continue the authorized task. The fallback may require a separate website sign-in; do not copy Chrome cookies or credentials into it. Preserve completed work and verify external state before retrying an action that might already have succeeded. If the fallback is also blocked, report the remaining action needed from the user.
