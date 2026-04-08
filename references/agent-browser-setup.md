# agent-browser Setup

Use this reference when `feishu-bulk-export` is triggered on a machine that does not already have `agent-browser` ready.

Preferred domestic reference:
- [SkillHub agent-browser page](https://skillhub.tencent.com/skills/agent-browser)

Upstream references:
- [agent-browser README](https://github.com/vercel-labs/agent-browser)
- [official agent-browser skill](https://github.com/vercel-labs/agent-browser/tree/main/skills/agent-browser)

## Goal
Get two things ready before running any Feishu export:
- the `agent-browser` CLI
- the official `agent-browser` skill folder

If this workspace includes the helper script below, prefer running it first and then using this document to resolve any reported blockers:

```bash
# from the skill directory
bash scripts/setup_agent_browser.sh --check-only
```

By default, the script searches for sibling skills in the same `skills/` root as this skill. If your runtime stores skills elsewhere, pass the location explicitly:

```bash
bash scripts/setup_agent_browser.sh --check-only --skills-roots "/path/to/skills"
```

## 1. Install the CLI

For users in mainland China, prefer the SkillHub-documented install path first:

```bash
# npm, recommended by the SkillHub page
npm install -g agent-browser
agent-browser install
agent-browser install --with-deps
```

`agent-browser install --with-deps` is mainly useful on Linux. On macOS it is usually enough to run just `agent-browser install`.

If that path is unavailable in the current environment, fall back to the upstream install options:

```bash
# Homebrew on macOS
brew install agent-browser
agent-browser install
```

```bash
# Cargo
cargo install agent-browser
agent-browser install
```

`agent-browser install` downloads Chrome from Chrome for Testing when needed. Existing Chrome, Brave, Playwright, and Puppeteer installations may also be detected automatically.

On Linux, if browser dependencies are missing, use:

```bash
agent-browser install --with-deps
```

To update later:

```bash
agent-browser upgrade
```

## 2. Install the official skill

If the runtime already exposes an `agent-browser` skill, reuse that installed copy first. That is the simplest path and avoids any extra setup for the caller.

If a local `agent-browser` skill is missing, prefer one of these options:

1. Copy the `agent-browser` skill directory from a machine or workspace that already has it installed.
2. If GitHub is reachable, clone the upstream repo and copy the skill folder from there.

GitHub fallback:

```bash
git clone https://github.com/vercel-labs/agent-browser.git
```

Copy `skills/agent-browser` from that repo into the local skills directory used by the runtime.

The exact root varies by environment, but the result should be a directory that ends with:

```text
.../skills/agent-browser/SKILL.md
```

If GitHub is not reachable, do not block the Feishu skill on a fresh clone of the repo. Reusing an already-installed `agent-browser` skill or syncing that folder from another accessible environment is acceptable.

## 3. Verify the CLI

Run a minimal smoke test:

```bash
agent-browser open about:blank
agent-browser snapshot -i
agent-browser close
```

If that works, the browser daemon and Chrome install are healthy.

## 4. Verify the skill

Confirm the runtime can discover the `agent-browser` skill by name.

The skill should describe browser automation tasks such as:
- opening websites
- clicking and filling forms
- taking screenshots
- scraping page content
- logging into sites

If the runtime lists available skills, check that `agent-browser` appears there before running `feishu-bulk-export`.

## 5. Recommended auth setup for Feishu

For one-off exports, prefer reusing an existing Chrome profile:

```bash
agent-browser profiles
agent-browser --profile Default open https://my.feishu.cn
```

For repeat exports, prefer a named persistent session or saved state:

```bash
agent-browser --session-name feishu open https://my.feishu.cn
agent-browser state save ./feishu-auth.json
```

Useful options:
- `--profile <name-or-path>` to reuse or persist Chrome state
- `--session-name <name>` to auto-save and restore cookies plus local storage
- `state save <path>` and `state load <path>` for explicit auth reuse

## 6. Security notes

- Treat saved auth state files as secrets because they may contain live session tokens.
- Do not commit auth files to git.
- If using remote-debugging or imported browser state, do it only on trusted machines.

## 7. When to stop and report a setup blocker

Do not start a Feishu export if any of these remain unresolved:
- `agent-browser` command is missing
- `agent-browser install` failed
- the runtime cannot discover the `agent-browser` skill
- the smoke test cannot open and snapshot a blank page

Report the setup blocker first, then continue with the export only after the environment is ready.
