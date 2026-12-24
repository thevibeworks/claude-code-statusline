# Claude Code Statusline

> Quota, context, cost, model, and git -- live in your Claude Code prompt.

[![tests](https://github.com/thevibeworks/claude-code-statusline/actions/workflows/test.yml/badge.svg)](https://github.com/thevibeworks/claude-code-statusline/actions/workflows/test.yml)
[![version](https://img.shields.io/github/v/tag/thevibeworks/claude-code-statusline?label=version&sort=semver)](https://github.com/thevibeworks/claude-code-statusline/tags)
[![license](https://img.shields.io/github/license/thevibeworks/claude-code-statusline)](LICENSE)
[![bash](https://img.shields.io/badge/shell-bash-4EAA25)](statusline.sh)
[![deps](https://img.shields.io/badge/deps-jq-blue)](#install)

<p align="center">
  <img src="assets/statusline-preview.svg" alt="Claude Code Statusline" width="100%">
</p>

<p align="center"><a href="https://thevibeworks.github.io/claude-code-statusline/"><b>Live animated demo →</b></a></p>

One Bash file that plugs into the official `statusLine` command hook. Shows
what matters: active model, context window, session cost, 5h / 7d quota with
reset times, prompt-cache health, extra-usage spend, git activity, and subscription tier.
When the numbers stop meaning what they appear to mean, the
[notice engine](#the-notice-engine) interprets them — cap projections,
expiring-surplus and underuse advice, which model caps first, out-of-band
quota re-bases, sibling-account relief.
No daemon, no telemetry, no npm.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/thevibeworks/claude-code-statusline/main/install.sh | bash
```

Downloads `statusline.sh` and the `usage-insight` skill to `~/.claude/`
and wires up `settings.json`. Re-run it any time to update: it replaces
the script but keeps the flags already on your `statusLine.command`. A
command that is not a plain `bash <path>/statusline.sh [flags]` (a wrapper,
a quoted path) is left untouched: when it already runs the installed script
there is nothing to change, otherwise the installer prints the line to set.
Restart Claude Code (or send a message) and the statusline appears.

**Requires:** Bash 3.2+ (macOS's `/bin/bash` works; 4.2+ reads the clock without a `date` fork), `jq` (and `curl` for the one-line install; the script itself never calls it). `STATUSLINE_SKILL=0` skips the skill;
`CLAUDE_CONFIG_DIR` targets another config dir.

### Install from a checkout

```bash
git clone https://github.com/thevibeworks/claude-code-statusline
cd claude-code-statusline
make install        # this tree -> ~/.claude, same installer, no download
make status         # installed vs tree, the settings command, the skill
```

`make install` runs `install.sh` with `STATUSLINE_SRC` set, so the local
path and the curl one-liner share one installer and cannot drift. It
refuses to install a `statusline.sh` that does not parse. `make
install-check` runs shellcheck and the test suite first; `make help`
lists the rest.

### Install via Claude Code

Paste this into Claude Code and it will set everything up:

```
Install claude-code-statusline: download https://raw.githubusercontent.com/thevibeworks/claude-code-statusline/main/statusline.sh to ~/.claude/statusline.sh, make it executable, and add a statusLine command entry to ~/.claude/settings.json pointing to it with padding 0.
```

<details><summary>Manual install / inspect first</summary>

```bash
# Download and inspect
curl -fsSL https://raw.githubusercontent.com/thevibeworks/claude-code-statusline/main/install.sh -o /tmp/install-statusline.sh
less /tmp/install-statusline.sh
bash /tmp/install-statusline.sh

# Or skip the installer entirely
curl -fsSL https://raw.githubusercontent.com/thevibeworks/claude-code-statusline/main/statusline.sh -o ~/.claude/statusline.sh
chmod +x ~/.claude/statusline.sh
```

Then add to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash ~/.claude/statusline.sh",
    "padding": 0
  }
}
```

</details>

## What It Shows

```text
project (main*)  +84/-14 1h30m $6.72 opus4.8[███░░░26%] [MAX|you] 5h[87%@14:30] 7d[75%@2d] ex[$16.29/$200 8% bal$4.66]
   |       |       |      |     |       |                |             |             |              |
 path   branch   edits   time  cost   model+context     user        5h quota      7d quota      extra usage
```

That is the whole default frame: one line. A second row appears only for a
`!` notice that says something line 1 does not (`! 5h caps ~05:18`,
`! 7d dry ~Tue 22:00`); the `+` advice and the week ledger are opt-in
(`--advisor always`, `--week auto|always`).

**Line 1 always fits.** Claude Code passes `COLUMNS` and cuts a wider row
with an ellipsis from the right — where the quota badges live. So line 1
stays within `COLUMNS - 4` by giving things up in value order, one step at
a time and only as far as it must: the trace URL collapses to `[cctrace]`,
then `+A/-D` goes, then the `[200k]` window tag, the tier inside the account
chip (`[MAX|@work]` -> `[@work]`), the reverse-video change tokens, the
trace chip, then the path block is cut with `…` (gone when under 6
columns), then time, cost and the account chip. The model and its context
bar, `fb`, `5h` and `7d` are never dropped, and neither are the pressure
badges (cache, effort, extra usage). `--order` sets where a chip sits, not
whether it survives. Width is display columns: a CJK or emoji character in
the path, branch or account name counts two (on bash 4+).

Every component earns its place:

| Signal | Why it matters |
|--------|----------------|
| Path and branch | Know where Claude Code is writing. Neutral grey; a dirty branch brightens to white with a `*`. |
| Trace chip | `[http://localhost:9317/s/c3a6e0f3]` when the session's wire is being captured by [cctrace](https://github.com/thevibeworks/cctrace) (`deva --trace`, or `cctrace` directly) — a full URL so terminals linkify it, deep-linking `/s/<sid8>` (cctrace >= 0.40) straight to *this* session's conversation scrolled to the newest turn; without a session id the link falls back to the `/trace` live page. `DEVA_TRACE_UI_URL` (exported by deva on traced create/reattach) outranks the container-side port, since only the host side knows the published port. **Line 1 must fit the terminal** (Claude Code hands the script `COLUMNS` and truncates or wraps anything wider, which throws every anchored row beneath the wrong edge), so when the full URL would not fit, the chip collapses to `[cctrace]` carrying the same target as an OSC 8 hyperlink — 9 columns, still one click on iTerm2/kitty/WezTerm — before anything else gives; under real pressure the chip goes entirely (see **Line 1 always fits** above). Session identity, so it sits on the left with path and branch, dim (red stays reserved for pressure). Detected from the trace env cctrace exports into the traced process (`CCTRACE_SERVER_PORT`), from the capture's CA plumbing (`NODE_EXTRA_CA_CERTS` under a cctrace dir), or from `DEVA_TRACE=1`; when only the plumbing is visible (older cctrace) the port resolves through cctrace's live-instance registry, matched by session id (sid8 prefix — the registry stores ids redacted), then project path, then by being the only live capture, with the fallbacks trusting heartbeat-fresh entries only. A traced session with no resolvable port still shows a bare `[cctrace]` — "recorded" matters even portless. |
| Activity | Session diff without opening git. |
| Time and cost | Track long sessions. Hours format above 60m (`1h30m`). |
| Model | Abbreviated: `claude-opus-4-8` becomes `opus4.8`, `claude-fable-5-1` becomes `fabl5.1` (`claude-fable-5` stays `fabl5`), `claude-sonnet-5` becomes `sonnet5`. A window tag appears only when the session runs **below** its family's default window, read from the window the CLI reports (`context_window_size`): `fabl5[200k]` when `CLAUDE_CODE_DISABLE_1M_CONTEXT=1` puts Fable on 200k and the bar re-bases with it. A 1M window is every current family's window, so it carries no tag (the old constant `[1m]` cost four columns and said nothing). |
| Effort | Compact lowercase badge: `lo` / `md` / `xh` / `max` / `ultra` / `auto` (`high` is the default and stays hidden). Dim for routine levels; `max` / `ultra` use the pressure color; `fast` shows in fast mode. |
| Context bar | Merged with model. Green / yellow / red by window pressure. On 1M sessions the bar also carries **rewrite exposure** — what a cold cache re-bills: yellow past 200k tokens, red past 800k — the % alone looks calm (320k = 32%) while a dead cache rewrites all of it at the write rate. Long context itself is standard-priced on every 4.6+ model, so the color is about the rewrite, never a per-token premium. Sized from the CLI's `prompt_cache.recache_tokens_if_cold` on Claude Code 2.1.251+, else `context_window.total_input_tokens`. The percentage is Claude Code's own `used_percentage`, which since 2.1.336 counts toward the auto-compact window, like `/context` — not the full window. A real 0% (e.g. right after `/compact` resets the window) renders a visibly empty bar `[░░░░░░0%]` — the snap to empty *is* the refresh signal. A null reading (before the first response) draws no bar; only a CLI too old to send `context_window_size` falls back to the transcript. Changes flash for ~60s in reverse video: `[█░░░░░30%]+9` while filling, `[░░░░░░3%]-27` right after a compaction. Cost flashes the same way, cents-precise: `$7.90+.37`. |
| User tier | Neutral white-weight (MAX bold, PRO normal, dim otherwise) — identity, never a status color. Truncated display name. |
| Quota | Integer percentages. The 5h badge always carries its reset time while a window is live — `5h[42%@14:30]` reads "42% used, resets at 14:30" — because on a 5h horizon the reset is the number you plan the current sitting around. Wall-clock, not a countdown, on purpose: Claude Code re-renders the statusline on activity and at a few known instants (a rate-limit reset, a prompt-cache expiry), never on a clock unless you set `statusLine.refreshInterval`, so a relative "@1h38m" silently decays into a lie during an idle gap, while "@14:30" stays true in a frozen frame. (The 7d badge is hybrid: day-relative `@5d` while the reset is >= 24h out — decays one day per day, mild and narrow — switching to the same wall-clock `@04:00` inside the last day, where an `@6h`/`@<1h` countdown decayed by the hour exactly when pressure keeps the suffix visible.) When a window's utilization climbs between renders, a reverse-video `+N` token appears right after the badge for ~60s: `5h[44%@14:32]+2` means "you just burned 2%". A drop (window reset) stays quiet — the fresh low number is its own signal. **7d is forecast, not leveled**: a learned per-weekday burn profile (EWMA over your own usage history) plus your recent 24h burn project whether the quota outlasts the window — your heavy Tuesday counts more than a generic average. The verdict is color alone; under pressure the badge shows when relief arrives: `7d[44%@5d]` red means "at your pace, dry days before the reset 5 days from now"; inside the last day it reads `7d[92%@04:00]` — resets at 04:00. Cold start (<14 days history) falls back to window-average pacing. Recovery color when reset is imminent. **Model-scoped weekly quota**: when the usage API carries a per-model weekly limit (`limits[]`, `kind=weekly_scoped`) for the model your session is running, it renders right after the model+context block — `fabl5[12%] fb[67%]` on a Fable 5 session, `op[33%]` on Opus — because the quota is a property of the model you're running, not of the account-wide 5h/7d cluster. It's a weekly number (same reset as the 7d badge), scoped to one model. Other models' scoped quotas stay hidden: only the limit constraining *this* session is signal. Supersedes the legacy `seven_day_opus`/`seven_day_sonnet` fields, which the API now sends as null. |
| Extra usage | Monthly spend and limit. `--extra auto` shows when quota runs out. |
| Week row | **A row of its own, under the badges**: `5h ▅█▄▮▯ 0.9✕ @23:00  7d ▅▂▃ ▄▅▁▄▅ …▮▯▯...▯(✕19) 0.7✕ @Wed 09:00` — this sitting hour by hour on a fixed five-slot axis (the hollow run is the hours left), the week as its 5h windows (day-gapped, the far future folded to a counted `...▯(✕19)`), height = what each cell burned, `▮` = now. `×` marks where the pool runs dry on the week; each strip ends with its pace and reset. Reconstructed from your own usage log. Off by default; `--week auto` shows it once there is history to show, `--week always` whenever a window is live. See [Week row](#week-row). |
| Deadman | **Invisible until a switch is armed.** Surfaces [deadman](https://github.com/thevibeworks/deadman) — a dead man's switch that hands the session off when you stop responding. `[☠ armed 42m]` (dim) counts down to the auto-handoff; `[☠ warned 3m]` (yellow) means the phone warning went out; `[☠ due]` means the handoff fires imminently. Sits on the left lane next to the path — it describes this session's lifecycle, not a quota. One `command -v` when the tool is absent, one fast file read when present; nothing armed renders nothing. `--deadman off` disables it. |
| Cache health | **Quiet until it bites.** While you work the prompt cache is always freshly ~1 TTL from expiry, so `auto` spends no width on a deadline. It speaks when the cache dies and when a rewrite happens: `≡cold 419k` when Claude Code (2.1.337+) re-renders an idle session at the cache's expiry — what your next turn will re-cache, yellow, bold red past 200k — and `≡!419k` the instant you resume onto a dead cache (idle longer than the TTL) or a mid-session prefix collapse — a 419k-token re-cache at the write rate (20x a read on most models, 80x on Fable 5.1 where reads cost 0.025x), and a burn on your 5h/7d quota on subscriptions. **Bold red past 200k** — the heavy rewrite. `≡~` while a large prefix rebuilds. On Claude Code 2.1.251+ the badge reads the CLI's own `prompt_cache` ledger: a miss is what the CLI counted as one, a compaction rebuild shows `≡~` rather than `≡!`, and the TTL and deadline are exact; older CLIs keep the inferred detector. `--cache always` additionally keeps the freeze-safe deadline `≡@15:20` (last request + TTL; a past time in a frozen frame reads "expired at 15:20"). Without the ledger, TTL defaults to 1h (claude.ai subscriber sessions) or 5m (API-key auth); an observed usage breakdown overrides it. The `≡` glyph (U+2261) reads as stacked cache layers — one terminal column, quiet and distinct. |

**Color follows three lanes** so a glance is unambiguous: **status**
(green/yellow/red) = pressure *only* — quota, context, cache, the rewrite
exposure past 200k, expensive effort; **identity** (magenta/cyan/blue; fable = bright
red, matching its Claude Code TUI color) = model family; everything else is
**neutral** grey/white. Warm status color always means "near a limit or cost."

## vs Built-in `/statusline`

| Feature | `/statusline` | This repo |
|---------|:-------------:|:---------:|
| Context bar, cost, git | Yes | Yes |
| Live 5h / 7d quota | -- | Yes |
| Extra usage | -- | Yes |
| Quota reset time | -- | Yes |
| No requests of its own: quota comes from what Claude Code already has | -- | Yes |
| Old numbers wear their age (`~2h`) | -- | Yes |
| `--extra` display gating | -- | Yes |
| Tier display + model abbreviation | -- | Yes |
| 5 themes, 9 bar styles | -- | Yes |
| Prompt cache break detection | -- | Yes |
| Change flash on every refresh (`+.37` cost, `+9`/`-27` context, `+N` quota) | -- | Yes |
| Model-scoped weekly quota (`fb`/`op`/`sn`) | -- | Yes |
| Week row: the 5h window by the hour, the 7d period as 5h windows, what each cost | -- | Yes |
| Works behind trusted mitm proxies (NODE_EXTRA_CA_CERTS) | -- | Yes |
| 520 bats tests + CI | -- | Yes |

## Configuration

Flags go in the command string in `~/.claude/settings.json`:

```json
"command": "bash ~/.claude/statusline.sh --theme developer --extra on-limit"
```

| Flag | Values | Default |
|------|--------|---------|
| `--theme` | `minimal`, `compact`, `detailed`, `developer`, `manager` | (none) |
| `--style` | `unicode-blocks`, `single-block`, `bracketed-bars`, `filled-dots`, `square-blocks`, `line-segments`, `ascii-bars`, `percent-only`, `fraction-display` | `unicode-blocks` |
| `--order` | Comma-separated: `activity,time,cost,model,user,quota,extra` | all |
| `--path-display` | `project`, `cwd`, `full`, `relative` | `project` |
| `--alignment` | `left-right`, `right-left`, `center` | `left-right` |
| `--extra` | `auto`, `always`, `on-limit`, `off` | `auto` |
| `--cache` | `auto`, `always`, `off` | `auto` |
| `--advisor` | `auto`, `always`, `off` — the pinned notice: `auto` speaks only a `!` wall line 1 does not show, `always` adds the `+` advice and the weekly budget, see [The notice engine](#the-notice-engine) | `auto` |
| `--week` | `off`, `auto`, `always` — the 5h + 7d ledger row with pace and reset, see [Week row](#week-row) | `off` |
| `--notice` | `auto`, `off` — the fading row 3 (a new notice explained in full for ~90 s), see [The notice engine](#the-notice-engine). `STATUSLINE_NOTICE` sets it too | `auto` |
| `--deadman` | `auto`, `off` — [deadman](https://github.com/thevibeworks/deadman) switch chip | `auto` |
| `--debug` | Write logs to `~/.claude/statusline/logs/statusline.log` (1 MiB, one `.1` backup). Fork-free (one `stat` per render), and redacted at the source: stdin is logged as JSON for replay with the session name, `cwd`, the transcript path, `workspace`/`worktree` and any `*_dir`/`*_path`/`url` field masked; paths under home are written as `~/`; no API response body, email, name, account or org id is logged | off |
| `--test [json]` | Render with mock data | off |

### Themes

| Theme | What it does |
|-------|-------------|
| `minimal` | Model + context + user. Extra off. |
| `compact` | Everything. Unicode bars. Project path. |
| `detailed` | Bracketed bars. Working directory. |
| `developer` | Full path. Filled dots. Right-aligned. Extra on-limit. |
| `manager` | Percent-only. Cost first. Centered. |

### Extra Usage Gating

```text
--extra auto        5h[24%@14:30] 7d[10%]                               (calm, hidden)
--extra auto        5h[87%@14:30] 7d[10%] ex[$19.52/$200 10%]           (5h >= 80%, shown)
--extra always      5h[24%@14:30] 7d[10%] ex[$19.52/$200 10% bal$4.66]  (always shown)
--extra on-limit    5h[87%@14:30] 7d[10%] ex[$19.52/$200 10%]           (same as auto minus extra_util gate)
--extra off         5h[24%@14:30] 7d[10%]                               (always hidden)
```

`auto` (default) shows extra when quota runs out (5h >= 80%, 7d >= 70%) or
extra budget is pressured (utilization >= 50%). Compact by default, actionable
when it matters.

### Prompt Cache

```text
--cache auto        fabl5[42%]                            (healthy: silent — no width spent)
--cache auto        fabl5[5%] ≡~                          (a large prefix is rebuilding)
--cache auto        fabl5[43%] ≡cold 419k                 (idle past the TTL: the next turn re-caches 419k)
--cache auto        fabl5[43%] ≡!419k                     (resume onto a dead cache: 419k rewrite; BOLD red >200k)
--cache always      opus4.8[21%] ≡:1h@14:20               (opt in to the freeze-safe deadline; :1h = observed TTL)
--cache off         opus4.8[21%]                          (disabled; no state writes)
```

**Why healthy is silent.** The server refreshes the cache TTL on every request,
so while you work the cache is always freshly ~1 TTL from expiry — there is no
honest "expiring soon" to show, and a deadline that's always ~an hour out is
pure width. The expiry only becomes *real* during an idle gap. Claude Code
2.1.337+ re-renders the statusline when a warm cache reaches its
`expires_at`, and that frame shows `≡cold <size>` (`prompt_cache.warm`
false, `recache_tokens_if_cold`): the cost of the next turn, before you send
it. On older CLIs no warning can appear while you're away, and the honest
moment is when you come back: the first post-idle render sees
activity resume after a gap longer than the TTL and reports the rewrite as
`≡!Nk`, sized at the re-cached prefix (`≡!419k`), **bold red past
200k** — the heavy rewrite. On Claude Code 2.1.251+ the CLI sends its own
`prompt_cache` ledger (misses, expected rebuilds, tokens re-cached, TTL,
expiry) computed from every response, including the turns the 300ms render
debounce skipped — when present it drives the badge: a miss is what the CLI
counted, a compaction rebuild shows `≡~` instead of `≡!`, and the deadline is
exact, and when the CLI names the miss's cause (`last_miss_cause`) the long
form says it on the row below while the badge holds:
`! cache miss 419k · messages rewritten`. Older CLIs keep the inferred detector, which keys off the stale
activity anchor rather than the one-frame collapse. Either way breaks are held
~60s so a busy turn's refresh doesn't erase them. A cache miss re-caches the
whole prefix at the write rate — 20x a cache read on most models, 80x on
Fable 5.1 where reads cost 0.025x — and on subscription plans the rewrite
burns 5h/7d quota too.

The activity anchor is the last observed *usage change*, not the last render —
Claude Code also re-runs the statusline on vim/permission/model changes with
unchanged usage, and re-stamping there would fake a warm cache.

**The freeze-safe deadline, on demand.** `--cache always` adds `≡@15:20`
(last request + TTL): a past time in a frozen frame reads "expired at 15:20",
so you can decide *before* typing whether to resume this session or start
fresh. Wall-clock, never a countdown — "expires in 43m" rendered an hour ago is
a lie, "@15:20" stays true however stale the frame is. Claude Code's statusline
stdin exposes aggregate cache tokens only, not the `ephemeral_1h/5m` breakdown,
so the TTL is assumed from how the CLI actually requests caching (verified in
traces): **1h for claude.ai subscriber sessions, 5m for API-key /
custom-endpoint auth** (the CLI's `FORCE_PROMPT_CACHING_5M` /
`ENABLE_PROMPT_CACHING_1H` overrides are honored). An observed breakdown wins
and renders its class as provenance (`≡:5m@14:25`). Known gap: a subscriber
session that started while on overage is latched to 5m server-side, invisible
here — the `≡!Nk` badge still reports the miss after the fact.

### Where the numbers come from

The statusline makes no network request and never reads a token. It shows what
Claude Code already has:

| Numbers | Source | Fresh when |
|---------|--------|------------|
| 5h and 7d | `rate_limits` on stdin, from the headers of Claude Code's last API response | every response, in any session |
| Per-model weekly (`fb`), extra usage, limit resets | the reading Claude Code keeps in `~/.claude.json` | someone runs `/usage` |
| Account and plan | the login Claude Code keeps on disk | you sign in |

One session's response updates every session on the account, in every
container that shares `~/.claude`, and [ccpace](https://github.com/thevibeworks/ccpace).
An idle session repeats the numbers it last heard for as long as it sits there;
those never overwrite newer ones.

A number nobody has confirmed for half an hour wears its age: `7d[34%]~2h` was
last seen two hours ago. The 5h and 7d refresh themselves on your next message.
Each number has its own clock, since
some sessions report no 5h. For `fb`, type `/usage`. A window that has reset reads as empty, not as its last
number.

What this gives up: usage from claude.ai or another machine shows only once
Claude Code hears about it here, and the prepaid balance is gone unless Claude
Code's own reading carries it.

### Try It Locally

```bash
echo '{"model":{"id":"claude-opus-4-8[1m]","display_name":"Opus"},"cwd":"/tmp/project","workspace":{"current_dir":"/tmp/project"},"cost":{"total_cost_usd":6.72,"total_lines_added":84,"total_lines_removed":14,"total_api_duration_ms":5400000},"version":"2.1.139"}' \
  | bash statusline.sh --test
```

## Week row

Opt-in: `--week auto` or `--week always` (default `off`). Line 1 says how
much of each window is left; the week row says where it went — one
grammar at two scales, directly under the badges. Row 2 mirrors line 1: the [pinned notice](#the-notice-engine) on the left,
evidence on the right, the gap between them absorbing the width, the
right edge shared with line 1:

```text
proj (main*)           +84/-14 8m $6.72 fabl5[██░░42%] fb[66%] [MAX|@work] 5h[38%@23:00] 7d[39%]
3✕5h left · lands ~52%   5h ▅█▄▮▯ 0.9✕  7d ▅▂▃ ▄▅▁▄▅ ▄▄▂▃▂ ▅▁▃▂▂ ▁▁▁▄▅ ▁▁▁▅ ▆▆▁▃▮▯▯ 0.7✕ @Wed 09:00
```

The 5h strip prints no reset: line 1's `5h[38%@23:00]` already carries
it, and one badge per fact runs in both directions. The 7d badge shows a
reset only under pressure, so the 7d strip labels its own end until it
does.

The advisor sentence is compacted to the room line 1 leaves beside the
ledgers — weakest joint first (`;` the second voice, then `·` the tail
clause, then `,` a sub-fact), the leading fact last — so a calm frame is
two rows, not three. When fewer than 16 columns are left (narrow
terminals) the rows hang as a block instead: the ledgers meet line 1's
edge and the full sentence sits flush-left beneath them:

```text
proj (main*)       fabl5[██░░42%] fb[66%] [MAX|@work] 5h[38%@23:00] 7d[39%]
   5h ▅█▄▮▯ 0.9✕ @23:00  7d ▅▂▃ ▄▅▁▄▅ ▄▄▂▃▂ ▅▁▃▂▂ ▁▁▁▄▅ ▁▁▁▅ ▆▆▁▃▮▯▯ 0.7✕ @Wed 09:00
   budget ~3✕5h left · even 20%/win · lands ~52%
```

Each strip ends with its **pace** (used ÷ elapsed: `0.7✕` is on track,
`1.6✕` caps early — dim below 1✕, pressure-tinted from 1✕, hidden until
5% of the window has run: 15 min for 5h, ~8h for the week) and the **reset** its right edge stands
for (`@23:00` inside 24h, `@Wed 09:00` beyond) — axis labels for a
timeline, not badges restated. When the row shows, the advisor's calm
budget line shows with it (windows left, what even looks like, where
you land); pressure and surplus clauses still take its place when they
fire.

- **`5h`** — this sitting: the current 5h window as five hour cells,
  always all five, height = the 5h points that hour added (each positive
  step between consecutive samples credited to the hour the later sample
  fell in). Fixed width makes it an axis rather than a bar that grows at
  you, and it makes the hollow run after `▮` the answer to *how long have
  I got*: `▃▃▮▯▯` is two whole hours left after this one, no arithmetic
  and no second glance at the clock. What it does not draw is a forecast —
  no `×` wall. An empty cell is a fact (that hour has not happened); a dry
  one is a guess, and the guess is already owned twice, by the badge
  (`5h[38%@23:00]`) and by the notice (`5h caps ~14:20`, with its own
  gates and an exact time).
- **`7d`** — the week: the 7d period as its 5h windows (34 slots, oldest
  left, the last a 3h stub), height = the 7d points that window burned,
  with a thin gap at each local midnight so days read as clusters — and a
  day that held five windows shows it — without a ruler. History draws in
  full; the future folds only while folding pays: with more than ten cells
  ahead, two hollow cells after `▮`, then `...▯(✕28)` — 28 more 5h windows
  **after the one you are in** (`×` red when the tail projects dry). That
  count is the budget line's own `~28✕5h left`, priced from the same
  instant: one row, one arithmetic. Ten cells or fewer — the last ~2 days
  of every week — draw in full, because the cells stopped being all alike:
  once the learned rest model knows your hours, a hollow cell you
  sleep through most of draws **dim**, so the drawn tail is a shape
  (tonight, the night, tomorrow morning), not a count. The `week`
  subcommand's wide ledger still draws every slot.

| Cell | Meaning |
|------|---------|
| `▂▃▄▅▆▇█` | a cell that ran; height is the points it burned (`▂` <= 2, `▅` <= 11, `█` > 20) — the same scale in both strips, so a full window and a full week read the same height |
| `▁` | the baseline: ran and cost under a point, or ran idle inside the log's coverage. The shortest bar of the same Block Elements run as `▂▃▄`, so the zero line shares their font, width and height — it used to be `ˍ` (U+02CD), a modifier *letter*, which terminals resolve through the text face and which broke the strip's metrics mid-row. Override with `LEDGER_BASE_GLYPH` |
| `░` | unknown: the log has no sample for that cell (never drawn as idle — a gap in the record is not a quiet session) |
| `▮` | the cell you are in now |
| `▯` | a cell still ahead of you — the hollow of `▮`, an empty slot waiting. On the 5h strip the run of them is the hours left in the window. **Dim** when your learned hours say you sleep through most of it (under half the cell awake): capacity on the grid that is not really available. A reader who cannot see the tint loses nothing actionable: a dim `▯` is still a window ahead |
| `×` | the dry mark — **in the folded token only** (`...×(✕28)`: the tail projects dry). A future cell is a slot, never a verdict: the wall belongs to the notices, which state the exact time (`7d dry ~Tue 22:00`, `5h caps ~14:20`) instead of overwriting windows on the grid |
| `...▯(✕28)` | the folded 7d future: 28 more 5h windows after the one you are in, one token instead of a run of hollow cells (`×` red when the tail ends dry). The count is what the budget line prices — not the number of cells the fold happened to hide |
| `✕` | not a cell — the multiplication sign, the row's one operator (`...▯(✕28)`, `0.7✕`, `19✕5h left`). Deliberately not `×` (U+00D7), which is already a reading: cells are the ink, the operator is punctuation, and `...×(×28)` has to say both at once. One terminal column and no emoji fallback, so the row still meets line 1's edge; override with `MULT_GLYPH` (`╳` and `✖` look stronger but are ambiguous-width and emoji-presentation respectively) |

Burn cells take their badge's pressure color; everything else is neutral,
so the row never adds an alarm channel of its own. Both strips are
reconstructed from `usage.jsonl` — the samples every render has been
logging — keyed by each 5h window's `resets_at`, or, for a sample with no
5h window (`five_hour: null`, as on 2.1.337 Fable sessions), by the 5h slot
of the period its timestamp falls in. Reading down the column:
`7d[39%]` -> the strip that spent those 39% -> the advisor clause that
projects the rest. Freeze-safe by construction: `▮` moves at cell
boundaries and every other cell is history.

`--week off` (default) never draws it: the default frame is line 1.
`--week auto` draws the row only once the log holds a sample for either
period — a fresh install gets no `░░░▮` row that says nothing the badges
don't. `--week always` draws it whenever a window is live. The 7d strip is the same one `statusline.sh week`
prints; both are cached in `week.cache`, which the background pass
rebuilds when the log grows and the row is on — a render only reads it, so
it never pays for the scan. Interoperates with
[ccpace](https://github.com/thevibeworks/ccpace), which draws the same
week ledger from the same log.

## The notice engine

Line 1 is the numbers; the notice engine is what they *mean*. Readers
turn the live account into notices, each carrying a short form and a
long one:

```text
proj (main*)          +84/-14 8m $6.72 fabl5[██░░42%] fb[91%] [MAX|@work] 5h[38%@23:00] 7d[55%]
+ fb 91% vs 7d 55% · go op   5h ▅█▄▮▯ 0.9✕  7d ▅▂▃ ▄▅▁▄▅ … ▆▆▁▃▮▯▯ 0.6✕ @Wed 09:00
+ fb weekly 91% against 7d 55% · the model caps first, not the account; op sits at 33%, so run it for the bulk
```

(That frame is `--advisor always --week auto`.) **By default the engine
speaks only in the `!` voice**, and only with a fact line 1 lacks: its
highlighted number must not already be on line 1, so `! 5h capped · back
~04:00` beside `5h[cap@04:00]` earns no row, while `! 5h caps ~05:18` and
`! 7d dry ~Tue 22:00` do. A calm frame is one row. `--advisor always`
adds the `+` and `-` voices; so does turning the week row on, since the
ledgers and the budget derived from them are one unit.

**Row 2 pins** the top notice, compacted to the room the ledgers leave —
it stays while the condition holds. **Row 3 flashes** the *next* notice
in full — never the pin's own sentence, which row 2 is already carrying
— and only for ~90 s after that condition first appears in this session:
the explanation arrives once, then gets out of the way and leaves the
pin. One thing to say means one row, not the same sentence at two
lengths. A flash that truncation has cut below a readable sentence is
dropped rather than shown as a stub. The number you act on is **bold**.

Three voices, one hue each:

- **pressure** — `! ...` in yellow/red: a wall between here and a reset.
- **opportunity** — `+ ...` in cyan: capacity about to expire unused, a
  model with room, a free sibling account. Cyan can never mean pressure.
- **budget** — `- ...` in dim: the calm week in one breath.

One voice per window per frame (`5h`, `7d`, `fb`, `acct`), so two
clauses about one window can never disagree.

| Notice | What it knows that line 1 doesn't |
|--------|-----------------------------------|
| `! fb capped ~Thu 07:00` | The weekly limit scoped to *this session's model* hit 100%: that model is gone until then. The long form names a model that still has room. |
| `! 5h capped · /low-priority uses 7d` | The shorter session window bound while the weekly pool still has room, and this session's transcript says Claude Code actually offered lower-priority mode. The statusline does not infer eligibility from headroom. |
| `+ lower priority · 47% of 7d left` | This session enabled the bypass. Requests may wait for spare capacity and now draw against the weekly pool; the lower-priority allowance itself is not exposed to statusline scripts, so no allowance percentage is guessed. |
| `! 5h caps ~05:18` | Linear projection off this window's own pace: you hit the wall before the reset. Long form adds how long you'd sit blocked. |
| `! 7d dry ~Thu 09:00 · hard stop` | The learned per-weekday burn profile (EWMA over your own history), not a straight line — your heavy Tuesday counts more than an average, and the learned hour-of-day shape puts the dry point where you are awake to act on it instead of at 03:00. Tail says what happens at 100%: extra billing, or a stop. |
| `+ fb 91% vs 7d 55% · go op` | **The relation** between two badges: the *model* caps before the account does. Switching models buys the week's remaining capacity back; the roomiest other `weekly_scoped` limit in the payload gets named. When the model's own wall is projected before its reset it turns pressure and the pin carries the time line 1 lacks: `! fb caps ~Mon 14:00 · go op`. |
| `+ fb ~22% expires at this mix` | **The mirror of the row above**: the *account* caps first, so the model's remaining pool cannot all be spent. Both counters run from one reset instant, so their live ratio is this week's mix rate: at 81% / 63% the 19 account points left carry ~15 of the model's 37, and the other 22 expire where nothing can reach them. Running the scoped model heavier is what moves the mix. |
| `+ 7d rebased 53%→12%` | Utilization fell *inside* one window instance: burn never runs backwards, so this is a plan change or an out-of-band reset. The projections restart; the ledger still draws the old period. |
| `+ last 5h of the week · 47% unused` | The 7d window resets inside this 5h window: no later window exists to spend the remainder through. |
| `+ 47% unused · spend it` (or `· ~33% expires even at full burn`) | Expiring surplus, feasibility-checked against your learned `pct_per_window`: "spend it" only when full-tilt burn can actually consume it. |
| `+ 5h ~40m left · 70% unused` | Said only when the *week* is stranding capacity — an unspent 5h window is otherwise headroom, not waste, since the 5h window is a rate limit and not a budget. |
| `+ ~62% will expire · go heavier` | On pace to strand a large chunk of the subscription. Speaks only to an engaged, unsqueezed session. |
| `+ work 5h[8%] free` | A sibling account in the same shared home is idle while this one is pinned. |
| `19✕5h left · lands ~52%` | The calm budget: runway plus the destination. The long form carries all three clauses — `budget ~19✕5h left · ~13 awake · even 1.6%/win · lands ~52%` — and names each for what it is: `even N%/win` is the **ration** (spend that per window and the pool lands exactly on 100), `lands ~N%` is the **prediction** (spend like you have been and you end up here). `~13 awake` is how many of those windows fall in hours you have actually burned in (the learned `hour_profile`); it shows only when it cuts the count, and `even` then divides by it — a ration you can only hit by not sleeping is not a ration. Row 2 keeps the landing, because the count is already drawn on the strip beside it and the ration is surplus ÷ count, but where the week ends up is nowhere else on screen; with no projection yet the row falls back to the ration. 19 counts the windows **after** the one you are in — the window you are inside is where you are, not what you have left, and it is already drawn as `▮` and priced by `5h[38%]`. The count holds steady inside a window and steps down by one at each rollover. It wears no sigil — `!` and `+` interrupt, the week's resting reading does not. |

`--notice off` keeps row 3 quiet; `--advisor off` silences both. `--check`
and `--week` print the long form, since a terminal command has a whole
line to spend.

At a spent session window, line 1 renders `5h[cap@04:00]` rather than
`5h[100%]` or the occasional API value `5h[101%]`. Once the window binds,
`cap` is the state and the reset is the number to plan around.

## The waste ledger

The advisor prevents waste prospectively; `report` proves it
retroactively. It replays the usage log the statusline has been writing
all along and ledgers every closed window — what you used, what expired:

```bash
$ ~/.claude/statusline.sh report          # or --days 90
usage report - work (last 28d, 79 samples)

7d windows closed: 1
  Tue 07-28 00:00  used 51%  expired 49% (~4.7 ✕ 5h windows unused)

5h windows closed: 3   avg 95% at close   2 hit the cap
exchange rate: one full 5h window = ~10.46% of the week (~9.6 windows/week, learned)
rhythm: rest ~00:00-08:00 · 16h awake/day (learned)

week in progress: 5% used, resets Mon 08-03 23:59
```

That "expired 49%" line is the subscription math nobody shows you: half
a week of paid capacity, gone. The windows-worth figure uses the same
learned `pct_per_window` ratio the advisor's feasibility check uses, and
"week in progress" runs the same learned projection — the surfaces
cannot disagree.

Honest limits: a window's final utilization is the last sample before
its reset, so usage from other devices after your last local render is
invisible, and a week you never opened a session in never appears at
all. The ledger reports what the log observed, nothing more.

## Scripting: `check` and `session-summary`

The statusline never runs when you're away — exactly when expiring
capacity needs a voice. Instead of shipping a daemon, `check` exposes
the advisor's judgment as an exit code; you provide the plumbing (tmux
segment, cron, CI):

```bash
~/.claude/statusline.sh check
# stdout: the plain advisor text, or "calm" / "unknown: ..."
# exit 0 calm | 1 opportunity (+) | 2 pressure (!) | 3 unknown/stale
```

```bash
# cron: nudge yourself when paid capacity is about to expire unused
*/30 * * * * ~/.claude/statusline.sh check; [ $? -eq 1 ] && notify-send "$(~/.claude/statusline.sh check)"

# tmux: advisor verdict in the status bar
set -g status-right '#(~/.claude/statusline.sh check)'
```

`session-summary` is the same idea for session retrospectives — one
line per session, built from the usage log, designed as a `SessionEnd`
hook (it reads the hook JSON on stdin):

```jsonc
// settings.json
"hooks": {
  "SessionEnd": [{"hooks": [{"type": "command",
    "command": "~/.claude/statusline.sh session-summary >> ~/.claude/statusline/session-summaries.log"}]}]
}
```

```text
session 8f3c02aa: 3h12m, 5h +34pts, 7d +4pts, claude-fable-5
```

Run it bare and it summarizes the last session in the log. Window
deltas are positive-delta sums, so a session that straddles a 5h reset
still reports what it actually consumed.

## The agent surface

Three layers, one source of truth: line 1 shows the numbers, line 2
says the one sentence that matters, and for the full conversation —
"should I start a heavy task now?", "which account has headroom?",
"what did I waste this week?" — there's a skill that teaches Claude
Code itself to read the state dir:

```bash
cp -r skills/usage-insight ~/.claude/skills/
```

Then just ask. The skill knows the state-dir contract
(`docs/api/state-dir.md`), the learned-forecast semantics
(`pct_per_window`, weekday profile, prediction calibration), and the
advisor's judgment rules — including the important one: never advise
what the data can't back. It reads the same files and runs the same
`report`/`check` subcommands, so all three layers always agree.

<details><summary>Why it asks Anthropic nothing</summary>

Until v0.42 the statusline polled `/api/oauth/usage` with Claude Code's login,
every 30 s to 5 min per account. In 14 days of traced sessions on one machine
that was 1,772 of the 1,781 calls to the endpoint, and 18 of its 19 rate-limit
answers. Anthropic also
[does not permit](https://code.claude.com/docs/en/legal-and-compliance)
third-party tools to route requests through plan credentials. Claude Code is
told the same numbers with every response, so the polling is gone, along with
its lock, its backoff and its `!429` badge.

- The credentials file is opened for the account id and plan name only. It is
  never written, and no token is used, logged or cached. The macOS Keychain is
  not opened.
- `~/.claude.json` is read at most once a minute per account, by one background
  pass that every session and container shares, and never during a render.
- When a runner mounts one account's credentials over a home that other
  accounts share, `~/.claude.json` is believed only if it names the same
  account.
- With `ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN` or `ANTHROPIC_BASE_URL` set,
  the quota, user and extra badges are skipped.

**One cache per account.** `~/.claude/statusline/` holds it (or
`accounts/<tag>/`), and per-session state stays under `sessions/`. Setting only
`CLAUDE_CACHE_DIR` keeps the legacy single-dir behavior. OrbStack resolves the
real Linux home via `getent passwd`.

</details>

<details><summary>Environment variables</summary>

| Variable | Default | Purpose |
|----------|---------|---------|
| `CLAUDE_CONTEXT_LIMIT` | auto | Override context token limit |
| `CLAUDE_7D_WORKDAYS` | unset | Skip weekends in the 7d pace deadline — quota you won't spend Sat/Sun no longer counts against runway (opt-in; the limit itself stays calendar-based) |
| `CLAUDE_DATA_DIR` | `~/.claude/statusline` | Account-scoped cache + usage log location |
| `CLAUDE_CACHE_DIR` | `$CLAUDE_DATA_DIR/sessions` | Per-session cache-health state |
| `STATUSLINE_DEADMAN` | `auto` | Default for the deadman chip (`auto`/`off`); the `--deadman` flag wins |
| `STATUSLINE_ACCOUNT` | unset | Account label for multi-account setups: renders an `@label` chip and moves account caches to `accounts/<label>/` so concurrent accounts stop sharing one quota cache |
| `DEVA_AUTH_TAG` | unset | Same as above, set automatically by [deva](https://github.com/thevibeworks/deva) from `--auth-with` (`auth-file-<stem>` -> `@<stem>`); `auth-default` means single-account and is ignored. Containers from pre-v0.18 deva without the tag are resolved from `DEVA_AUTH_METHOD`/`DEVA_AUTH_DETAILS` instead |
| `DEBUG_LOG` | `~/.claude/statusline/logs/statusline.log` | Debug log path |
| `DEBUG_LOG_MAX_BYTES` | `1048576` | Debug log size cap before rotation |
| `CLAUDE_CODE_MAX_OUTPUT_TOKENS` | `32000` | Output token reserve |
| `STATUSLINE_NO_SYNC` | unset | Render only: skip the background pass that reads `~/.claude.json` and rebuilds the forecast |
| `CLAUDE_CONFIG_DIR` | `~/.claude` | Claude config directory |

</details>

## Testing

```bash
npm exec --yes bats -- t/
```

520 tests across `t/statusline.bats` (501 statusline + integration) and
`t/install.bats` (19 installer) — `make check` runs shellcheck first. CI
runs on push and PR to `main`.

## Project Structure

```text
statusline.sh                Main script (one file, ~6200 lines)
DESIGN.md                    The language: rows, color lanes, glyphs, time, requests
llms.txt                     Agent-facing map of the repo
Makefile                     make install / status / check
install.sh                   Installer: curl one-liner or STATUSLINE_SRC=<checkout>
t/statusline.bats            Unit and integration tests
t/install.bats               Installer tests (mock curl, isolated $HOME)
t/helpers.bash               Sources real functions from statusline.sh
.github/workflows/test.yml   CI workflow
CHANGELOG.md                 Release notes
CONTRIBUTING.md              Contribution guide
docs/devlog/                 Implementation history
docs/api/oauth-usage.md      The usage payload Claude Code records, field by field
docs/api/state-dir.md        On-disk state contract for external readers (ccpace, agents)
```

## Design language

[DESIGN.md](DESIGN.md): rows, lanes, glyphs, time, requests — the rules
every badge follows, in one page.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Short version: keep it to Bash + `jq`,
no network calls, add tests, run `bats t/` before pushing.

## License

[MIT](LICENSE)
