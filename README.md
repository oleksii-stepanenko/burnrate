<p align="center">
  <img src="docs/logo.png" width="128" height="128" alt="Burnrate app icon">
</p>

<h1 align="center">Burnrate</h1>

<p align="center">
  <strong>See how fast you're burning through your AI coding agents.</strong><br>
  Token usage, cost and plan limits for Claude Code, pi, omp and Zed, live in your macOS menu bar.
</p>

<p align="center">
  <a href="https://github.com/oleksii-stepanenko/burnrate/releases/latest"><img src="https://img.shields.io/github/v/release/oleksii-stepanenko/burnrate?label=release&color=2a78d6" alt="Latest release"></a>
  <a href="https://github.com/oleksii-stepanenko/burnrate/actions/workflows/release.yml"><img src="https://img.shields.io/github/actions/workflow/status/oleksii-stepanenko/burnrate/release.yml?label=build" alt="Build status"></a>
  <a href="https://github.com/oleksii-stepanenko/burnrate/releases"><img src="https://img.shields.io/github/downloads/oleksii-stepanenko/burnrate/total?color=1baf7a" alt="Downloads"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-5.10%2B-F05138?logo=swift&logoColor=white" alt="Swift 5.10+">
  <a href="#install"><img src="https://img.shields.io/badge/Homebrew-cask-FBB040?logo=homebrew&logoColor=white" alt="Homebrew cask"></a>
</p>

<p align="center">
  <a href="#install">Install</a> •
  <a href="#features">Features</a> •
  <a href="#screenshots">Screenshots</a> •
  <a href="#how-it-works">How it works</a> •
  <a href="#privacy">Privacy</a> •
  <a href="#build-from-source">Build</a>
</p>

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/overview-dark.png">
  <img src="docs/screenshots/overview.png" alt="Burnrate dashboard: plan limits for Claude, GitHub Copilot and OpenRouter, token and cost totals, and usage per day by model">
</picture>

## Why

If you code with agents all day, the questions are always the same: *How close am I to my
5-hour limit? Which model is eating my tokens? What would this cost on the API? Is my
OpenRouter balance about to run out?*

Burnrate answers them at a glance. It reads the session logs your agents already write,
keeps a permanent history in a local database, and checks your plan limits in the
background, with no API keys to paste and nothing to configure.

## Install

```sh
brew install --cask oleksii-stepanenko/tap/burnrate
```

<details>
<summary><strong>First launch: allow the app in Privacy &amp; Security</strong></summary>
<br>

Burnrate is signed with a self-signed certificate and is **not notarized by Apple**, so the
first time you open it (and after each update) macOS blocks it:

1. Open **System Settings → Privacy & Security**
2. Scroll to **Security** and click **Open Anyway** next to Burnrate
3. Confirm with Touch ID or your password

No other permissions are needed.
</details>

Update with `brew upgrade --cask burnrate`. Uninstall with `brew uninstall --cask burnrate`,
and add `--zap` to also delete the usage history.

> [!TIP]
> Want to look around first? `open -n -a Burnrate --args --demo` runs the app on generated
> sample data. It reads nothing from your disk and makes no network calls.

## Features

- **Live plan limits in the menu bar.** Claude's 5-hour session and weekly windows
  (including per-model weekly caps), GitHub Copilot premium requests, and OpenRouter credits,
  key limits and free-model requests. Each is colour-coded, with reset countdowns.
- **Every token, per model, per day.** Input, output, cache read/write and reasoning tokens,
  stacked by model. Switch between all tokens, input + output, output only, or estimated cost.
- **Four agents, one view.** Claude Code (including sub-agents and advisor calls), pi, omp
  and Zed's agent panel. Filter to one agent with a click.
- **Sessions you can inspect.** Every session, with its title, project, models, duration,
  tokens and cost. Select one for a per-model breakdown and the tools it called.
- **When and where you work.** A weekday × hour heatmap, plus top projects and top tools.
- **Your own budgets.** For custom providers (a company endpoint, LM Studio, Ollama) or any
  other, set a daily, weekly or monthly limit on cost, tokens or requests, plus your own price
  per million tokens. It shows up as a quota card, measured from local usage only.
- **Cost estimates.** pi and omp report their own cost. Claude Code and Zed usage is priced
  at API list rates (Anthropic's, and OpenRouter's public price list for everything else), a
  yardstick for what your subscription or company endpoint is worth.
- **Every model at a glance.** Each model family has its own color and logo: Claude Opus,
  Sonnet, Haiku and Fable in their own hues, GPT, Gemini, Qwen, DeepSeek, Kimi and more. Versions
  of one family are shades of its color, so charts group naturally.
- **History that outlives your logs.** Claude Code deletes transcripts after 30 days. Burnrate
  keeps everything it has read, and backfills older days from Claude Code's stats cache.
- **Quietly always on.** It starts at login in the menu bar, restarts itself if it crashes,
  and shows a Dock icon only while the dashboard is open.
- **Native and light.** SwiftUI and Swift Charts, light and dark mode. The only dependency is
  zstd, to read Zed's compressed threads.
  It reads only the bytes appended since the last check.

## Screenshots

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/charts.png" alt="Usage by day stacked by model, model share donut, and per-agent totals"></td>
    <td width="50%"><img src="docs/screenshots/limits.png" alt="Plan limit cards and quota usage over time"></td>
  </tr>
  <tr>
    <td align="center"><sub><b>Usage by day and model share.</b> Hover any bar for the breakdown.</sub></td>
    <td align="center"><sub><b>Limits.</b> Every quota, plus how it moved over time.</sub></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/sessions.png" alt="Sessions table with the session inspector open"></td>
    <td><img src="docs/screenshots/models.png" alt="Models table with one model's daily history"></td>
  </tr>
  <tr>
    <td align="center"><sub><b>Sessions.</b> Select one for models, tools and cost.</sub></td>
    <td align="center"><sub><b>Models.</b> Select one to see its own daily history.</sub></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/activity.png" alt="Weekday by hour heatmap, top projects and top tools"></td>
    <td><img src="docs/screenshots/charts-dark.png" alt="The usage charts in dark mode"></td>
  </tr>
  <tr>
    <td align="center"><sub><b>When you work.</b> Heatmap, top projects and tools.</sub></td>
    <td align="center"><sub><b>Dark mode.</b> Every chart has its own dark palette.</sub></td>
  </tr>
</table>

<p align="center">
  <img src="docs/screenshots/menubar.png" width="300" alt="Menu bar panel with every plan limit, today's totals and active sessions"><br>
  <sub><b>Menu bar.</b> All limits, today's totals and active sessions, one click away.</sub>
</p>

<sub>Screenshots use the built-in demo data (<code>--demo</code>).</sub>

## How it works

```mermaid
flowchart LR
    subgraph disk["Your Mac"]
        CC["~/.claude/projects<br/>Claude Code sessions"]
        PI["~/.pi/agent/sessions<br/>pi sessions"]
        OMP["~/.omp/agent/sessions<br/>omp sessions"]
        ZED["Zed threads.db<br/>Zed agent threads"]
        CREDS["Stored logins<br/>(read-only)"]
    end
    CC & PI & OMP & ZED -->|new data every 10 s| DB[("Burnrate database<br/>usage.sqlite")]
    CREDS --> Q["Plan-limit checks"]
    Q <-->|every 2–5 min| API["Anthropic · GitHub · OpenRouter"]
    Q --> DB
    DB --> UI["Dashboard + menu bar"]
```

| Source | Read from | What Burnrate takes |
|---|---|---|
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | Tokens per API response, including sub-agents and advisor calls on their own model |
| **Claude Code archive** | `~/.claude/stats-cache.json` | Per-day, per-model totals for days whose transcripts are already deleted |
| **Claude Code profiles** | `~/.claude-<name>/projects/**/*.jsonl` | Same as Claude Code, for other config dirs (`CLAUDE_CONFIG_DIR=~/.claude-work`, `claude-gw <name>`). A dir with `settings.overlay.json` is a CORS Anywhere gateway profile: its rows get the gateway's provider (e.g. `github-copilot`) and the real upstream model, read from `cors-anywhere llm status <name> --json` |
| **Other Claude logins** | `~/.claude-<name>/plugins/oh-my-claudecode/.usage-cache-anthropic.json` | Limits or Enterprise spend that the oh-my-claudecode HUD cached for that login; its Keychain token is never read |
| **pi** | `~/.pi/agent/sessions/**/*.jsonl` | Tokens and the cost pi reports |
| **omp** (oh-my-pi) | `~/.omp/agent/sessions/**/*.jsonl` | Tokens and the cost omp reports; sub-agents roll up to their parent session |
| **Zed** | `~/Library/Application Support/Zed/threads/threads.db` | Tokens, requests and tools per agent thread; sub-agents roll up to their parent thread (see below) |
| **Claude limits** | `api.anthropic.com` with Claude Code's Keychain login | 5-hour, weekly and per-model limits, extra usage |
| **GitHub Copilot** | `api.github.com` with omp's (or pi's) Copilot login | Monthly premium requests |
| **OpenRouter** | `openrouter.ai` with every key omp and pi hold | Balance, key spend limits, free-model daily requests, spend |

### Refresh schedule

| What | Every |
|---|---|
| Session logs (only new bytes are read) and Zed threads (only changed threads are read) | 10 s |
| Claude limits | 2 min |
| GitHub Copilot quota | 5 min |
| OpenRouter | 5 min |

<kbd>⌘</kbd> <kbd>R</kbd> refreshes everything, but hits a quota endpoint at most once every 30 s.
After errors, each provider backs off exponentially, up to 30 minutes. The Claude endpoint's
rate limit is shared with other tools that poll it, such as the oh-my-claudecode HUD. When it
says "rate limited", Burnrate uses a recent reading from that HUD's cache.

### Cost estimates

pi and omp costs are what those tools report. Claude Code and Zed don't log cost, so their cost is an
**API-equivalent estimate** at list prices, with 5-minute and 1-hour cache writes priced
separately and fast mode at 2×. It shows what your subscription is worth; it isn't a bill.
Claude prices live in [`Pricing.table`](Sources/Burnrate/Core/Models.swift). Every other model
is priced from [OpenRouter's public model list](https://openrouter.ai/api/v1/models), downloaded
once a day without a key. A model OpenRouter doesn't list by its exact name is matched after
dropping a release suffix (`qwen3.8-flash-next` is priced as `qwen3.8-flash`), and its cost is
marked ≈ on the Models page. Models on local runtimes (LM Studio, Ollama) are free, and models
with no public price count as $0. Prices are re-applied to all history whenever they change.

### Budgets and custom prices

Custom providers have no quota API to read, so you set the limit yourself on the Limits page.
A budget belongs to one provider (as the agents name it, e.g. `OpenRama` for a Zed
`openai_compatible` entry). It measures cost, all tokens, input + output tokens or requests,
per day, per week (from a weekday you choose) or per month (from a day you choose). Burnrate
reads no keys and contacts nothing for this. It sums the usage already in its database.

A provider price (USD per million input, output, cache-read and cache-write tokens; cache
prices default to the input price) replaces the public list prices for that provider, and
also costs a tool logged as $0. It applies to all history, so cost budgets and every cost
chart use it.

### Zed

Burnrate reads Zed's own agent (the agent panel with Zed's built-in models, Copilot,
OpenRouter, Ollama and so on). Threads run by external agents, such as Claude Code over ACP,
are skipped, because those agents' own logs are already counted.

Zed stores tokens per thread rather than per response, and its messages have no timestamps.
So each time Burnrate sees a thread change, it records what was added since its last look, at
the thread's last-updated time. A thread you work on across several days is split across those
days only while Burnrate is running; history imported on first launch is dated at each thread's
last update. Requests are counted from the agent's responses. Zed only started keeping running
token totals in mid-2026. Older threads keep just the last request of each prompt, so their
token counts are a lower bound. Zed threads aren't counted in "zero-cache-read turns", because
Zed doesn't record cache reads per request.

## Privacy

- **Everything stays on your Mac.** The only network calls are the plan-limit checks, to
  Anthropic, GitHub and OpenRouter, and a daily download of OpenRouter's public price list,
  which sends no key or account details.
- **No prompts, replies or file contents are stored.** Per model response, Burnrate keeps
  time, agent, session, project folder, provider, model, token counts and cost. It also keeps
  session titles, tool names, and every quota reading.
- **Credentials are only read.** Burnrate reuses the logins Claude Code, omp and pi already
  store. It never writes them, never copies them into its database, and never refreshes them,
  because refreshing would rotate the token and sign the other tool out.
- **Your history is yours.** It's a plain SQLite file at
  `~/Library/Application Support/Burnrate/usage.sqlite`. Export it to CSV from the Help page,
  or delete it with `brew uninstall --zap`.

> [!NOTE]
> Rows are never deleted, even when the source log is. Claude Code prunes transcripts after
> about 30 days, so Burnrate's database becomes your long-term record. Setting
> `cleanupPeriodDays` in `~/.claude/settings.json` keeps the transcripts themselves longer.

## Open at login

On its first run from `/Applications`, Burnrate registers a per-user launch agent through
`SMAppService`. At login it starts in the menu bar only. If it crashes, launchd restarts it;
after a normal Quit it stays closed until the next login. Turn this off from the menu bar
panel, the Help page, or **System Settings → General → Login Items**.

## Build from source

Requires macOS 14+ and Swift 5.10+ (Xcode or the Command Line Tools). No dependencies.

```sh
git clone https://github.com/oleksii-stepanenko/burnrate.git
cd burnrate
./scripts/make-app.sh --release            # → build/Burnrate.app
./scripts/make-app.sh --release --install  # also copy it to /Applications
```

### Command line

The app binary has a few flags that are handy for scripting and debugging:

```sh
B="/Applications/Burnrate.app/Contents/MacOS/Burnrate"
"$B" --dump                    # ingest, then print totals per agent and model, plus live limits
"$B" --export usage.csv        # write every usage row as CSV
open -n -a Burnrate --args --demo # run on generated sample data
```

Also available: `--page overview|models|sessions|projects|limits|help` and
`--appearance dark|light`.

### Releasing

Pushing a `v*` tag builds, signs and packages `Burnrate.dmg`, publishes a GitHub Release, and
bumps the cask in [oleksii-stepanenko/homebrew-tap](https://github.com/oleksii-stepanenko/homebrew-tap).
See [RELEASE.md](RELEASE.md).

## Troubleshooting

<details>
<summary><strong>macOS says Burnrate "cannot be opened"</strong></summary>
<br>
That's Gatekeeper, because the app isn't notarized. Allow it under <b>System Settings →
Privacy &amp; Security → Open Anyway</b>. This is needed again after each update.
</details>

<details>
<summary><strong>The Claude card says "Token expired"</strong></summary>
<br>
Burnrate never refreshes Claude Code's login. Run any Claude Code command and the card
recovers on the next check.
</details>

<details>
<summary><strong>The Claude card says "Rate limited"</strong></summary>
<br>
Another tool polled the same endpoint recently. The card keeps showing the last good
reading, uses the oh-my-claudecode HUD's cache if it has a newer one, and retries with
backoff.
</details>

<details>
<summary><strong>An agent doesn't appear</strong></summary>
<br>
Burnrate only shows agents whose session folders exist. The Help page lists every source
with a ✓ or — next to it.
</details>

## Credits

Service and model logos come from [Simple Icons](https://simpleicons.org) (CC0). They are
trademarks of their owners and are shown only to identify each service. Burnrate isn't
affiliated with or endorsed by any of them.
