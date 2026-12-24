# DESIGN — the statusline's language

One glance, no reading. Every glyph, color and row below is a rule; if a
change breaks a rule, the rule wins or the rule changes here first.

## Rows

```
line 1   where · what · how much is left           (always)
row 2    the pin  |  where it went                 (a `!` fact line 1 lacks; ledgers opt-in)
row 3    the flash: that notice in full, fading    (~90 s after it first appears)
```

**The default frame is line 1.** A row has to earn its height: in auto
the pin is a `!` notice — a wall between here and a reset — whose number
line 1 does not already print (`5h caps ~05:18`, `7d dry ~Tue 22:00`;
never `5h capped · back ~04:00` beside `5h[cap@04:00]`). The `+` and `-`
voices are `--advisor always`; the ledgers are `--week auto|always`, off
by default. Measured before this rule: a pin in 454 of 458 renders,
mostly `+` advice re-printing the `fb` and `7d` numbers line 1 already
shows.

Row 2 mirrors line 1: advice left, evidence right, the gap absorbs the
width, the right edge is line 1's edge (never `COLUMNS`). The pinned
sentence compacts to the room the ledgers leave, cutting at the
rightmost joint (`;` a voice, `·` a clause, `,` a sub-fact) so it gives
up as little as possible; under 16 columns it drops to its own row and
the rows hang as a block: the
widest meets line 1's edge, the rest share its left edge. A lone row is
the block. Quiet is a row that does not exist.

**Line 1 fits `COLUMNS - 4`** (Claude Code's own margin; it cuts a wider
row with an ellipsis from the right, where the quota lives, and every
anchor beneath it goes wrong). The width is `COLUMNS` first — Claude Code
passes it on every run and keeps it current across resizes — then the
tty, then `tput`. Line 1 gives things up in value order, one step at a
time and only while it is still too wide:

```
trace URL -> [cctrace]   +A/-D   [200k]   MAX in [MAX|@tag]   +N flash tokens
-> the trace chip   -> the path block, cut with … (gone under 6 columns)
-> time   -> cost   -> the account chip
```

Never dropped: the model and its bar, `fb`, `5h`, `7d`, and the pressure
badges beside them (cache, effort, extra). Below that set (about 50
columns) the frame overflows rather than cut a reading in half. Width is
display columns, not characters: CJK and emoji count two, and where a
terminal may draw a character either way the count errs wide.
`--order` is position, never survival: activity listed first still goes
first.

Claude Code trims each row it renders (`.trim()` per line, 2.1.234), so
a block's padding rides behind a zero-width `\e[0m`: not whitespace, so
it survives; not ink, so it costs nothing.

**A number line 1 prints is not printed again below.** The 5h badge
always carries its reset while the window is live, so the 5h strip drops
its `@HH:MM` and spends those columns on the message; the 7d badge
carries one only under pressure, so the 7d strip labels its own end
until it does. The test is what line 1 actually rendered, not a
re-derivation of its gates.

## Line 1, left → right

```
path (branch*)  [trace]  [☠ deadman]     +A/-D  1h30m  $6.72+.37  model[ctx bar]  fb[67%]  [MAX|@tag]  5h[42%@14:30]+2  7d[75%@2d]  ex[$16/$200 8%]
identity ────────────────────────────    activity  time   cost      model         scoped   who         windows                 money
```

- Left = identity of *this session* (where, wire, lifecycle). Right = the
  account's numbers. Left is neutral; pressure lives right.
- One badge per fact. A number that already sits on line 1 is not repeated
  in a row below.
- A tag names the exception, never the rule. Every family runs a 1M
  window, so the model carries no window tag; `[200k]` appears only when a
  session runs below its family's default (Fable with
  `CLAUDE_CODE_DISABLE_1M_CONTEXT=1`).

## Color: three lanes

```
status     green / yellow / red    pressure ONLY: quota, context, cache, rewrite exposure, effort
identity   magenta / cyan / blue   model family (fable = bright red, its TUI color)
neutral    grey / white / dim      everything else; MAX bold, PRO normal
```

Warm always means "near a limit or a cost". Cyan in the advisor means
opportunity (`+`), never pressure. Bold marks *now* (`▮`, `[MAX`), not
importance.

## Time: freeze-safe

Claude Code re-renders on activity and at a few instants it knows ahead of
time — a rate-limit `resets_at`, a warm prompt cache's `expires_at`
(2.1.337) — never on a clock unless `statusLine.refreshInterval` asks.
Between those a frame can sit for hours. A relative time rots in it; a
wall-clock time stays true. The expiry render is also the one frame where
a dead cache's cost is knowable before it is paid: `≡cold 419k`.

```
@14:30            reset inside 24h — wall clock
@5d               reset > 24h out — decays a day per day (mild)
~05:18            projection ("caps ~05:18") — wall clock
52m before reset  future-to-future gap, both endpoints in the future
```

Never `in 1h38m`.

## Flash

A change since the last frame of *this session* shows for ~60 s in
reverse video: `+9` context, `-27` after compaction, `+.37` cost, `+2`
quota climb. Drops in quota (a reset) stay silent — the low number is its
own signal.

## The ledgers (row 2, `--week auto|always`)

```
5h ▄▄▮▯▯ 0.6x @04:00  7d ▅▂▃ ▄▅▁▄▅ ▄▄▂▃▂ ▮▯▯...▯(x14) 0.7x @Wed 09:00
```

One grammar, two scales. `5h` = this window as five hour cells; `7d` =
the period as 34 five-hour slots, oldest left, a gap at each local
midnight *in history only* — the run from `▮` on is contiguous. Both
strips draw their whole grid, so a strip is an axis and not a bar that
grows at you: it holds its width for the life of the window and `▮` walks
it. On the 5h strip that makes the hollow run the answer to *how long
have I got* — `▃▄▮▯▯` is two whole hours after this one.

What neither strip draws *in a cell* is a *forecast*. An empty cell is a
fact; a `×` is a guess, and the guess is owned already — the badge states
the end, the notice names the wall with an exact time (`5h caps ~14:20`,
`7d dry ~Tue 22:00`). The 5h strip learned this first; the 7d strip kept
its `×` cells only while the fold hid them, and unfolding called the
question — a run of `×××` was read live as *deleted windows*. A future
cell is a slot, never a verdict. Cells carry the shape, badges carry
state, notices do the warning. History draws in full; the live row folds
the 7d future after two kept cells into `...▯(x14)` — the 5h windows
*after* the one you are in, `×` in place of `▯` when the tail projects
dry, the one place the dry mark still draws (no per-cell shape exists in
a folded tail to say it). The `week` report still draws every slot. The count is the budget line's own,
priced from the same instant. The fold pays only while the tail is wider
than its own token: ten cells or fewer draw in full, because the future
stopped being one fact the day the cells learned your rhythm — a hollow
cell you sleep through most of draws *dim*, so the drawn tail is a shape
(tonight, the night, tomorrow morning), not a run of identical slots.
Unlearned, every `▯` stays plain and only the fold rule changes. Each
strip ends
with its pace (used ÷ elapsed; dim <1x, pressure ≥1x, hidden until 5% of the
window has run) and the reset its right edge is — axis labels, not restated
badges.

```
▂▃▄▅▆▇█    burned; height = points that cell cost (▂ ≤2 … ▅ ≤11 … █ >20)
▁          baseline: ran, negligible — the shortest bar of the same block
░          unknown — no sample; never drawn as idle
▮          now
▯          ahead — the hollow of ▮; on 5h, the hours left in the window;
           dim when your learned hours say you sleep through most of it
...▯(x14)  the folded future: 14 more 5h windows after this one (live 7d
           row, only while the tail is wider than this token); × in place
           of ▯ when the tail projects dry — the dry mark's only cell,
           since the wall's own notice states the exact time
```

Burn cells take their badge's pressure color; nothing else in the row is
colored. `▮` moves at cell boundaries; every other cell is history — the
row is freeze-safe by construction. Same glyphs, same math as
[ccpace](https://github.com/thevibeworks/ccpace)'s ledger.

## The notice engine (row 2 left, row 3)

Readers turn the live numbers into **notices**. One record per thing
worth saying:

```
rank  voice  scope  key  hl  short  long
```

- **rank** — value order. The top record is the pin.
- **voice** — `!` pressure (yellow/red) · `+` opportunity (cyan) · `-`
  budget (dim). Cyan can never mean pressure, so colour alone carries
  the stance.
- **scope** — `5h` / `7d` / `fb` / `acct`. One voice per scope per
  frame: two clauses about one window can never disagree.
- **key** — identity of the *condition*, not of the text. Row 3 shows a
  notice only while its key is new to this session (~90 s), so a long
  explanation arrives once and then gets out of the way. Never the pin's
  key: row 3 starts at the second record, so one condition costs one row.
- **hl** — the number the reader acts on: bold, then back to the voice.
- **short / long** — the pin, and the sentence for a surface with a
  whole line (row 3, `--check`, `--week`).

The pin stays while its condition holds. The flash fades. `--notice off`
keeps row 3 quiet; `--advisor off` silences both. In auto the engine runs
only the readers that can speak `!`, keeps only `!` records, and drops a
record whose **hl** line 1 already prints — the hl is the fact a row is
for. A pressure record's short form therefore carries its own number: the
steering notice under a projected model wall pins `fb caps ~Mon 14:00 ·
go op`, not `fb 91% vs 7d 55%` (both of which line 1 shows). A cache miss
with a known cause takes the flash slot the same way: `! cache miss 419k
· messages rewritten`, while the badge holds the miss.

What the readers know, beyond the badges:

```
fb capped ~Thu 07:00     the running model is gone until then
5h capped · /low-priority uses 7d
                         this session wall can be bypassed, and this session's
                         transcript proves Claude Code offered the mode
lower priority · 47% of 7d left
                         the bypass is active; the weekly pool is now the budget
5h caps ~05:18           this sitting hits the wall before its reset
7d dry ~Thu 09:00        the learned weekday forecast, not a straight line
7d dry ~Thu 09:00 · limit reset
                         a limit-reset grant is alive at that wall: the
                         stop is not a stop (`then a limit reset clears it
                         (1 left, until Tue 20:59)` in the long form)
7d capped · limit reset clears it
                         the week is spent and a grant can clear it now
reset expires ~Tue 20:59 a limit reset ends unused inside 48h (red inside
                         12h, and then it outranks a 5h cap: the cap lifts,
                         the grant does not come back). Long form names what
                         it would hand back and where to spend it
7d rebased 53%→12%       utilization fell INSIDE one window: a plan change or
                         an out-of-band reset moved the denominator, and the
                         ledger below still draws the old period
last 5h of the week      no later window exists to spend the remainder through
fb 91% vs 7d 55%         the MODEL caps first, not the account: switch, and the
                         week's remaining capacity comes back
fb ~22% expires          the ACCOUNT caps first: at this week's mix the 7d pool
                         runs out before the model's does, and what it cannot
                         reach expires unspent
5h ~40m left             throughput you cannot bank — said only while the week
                         has slack, since an unspent 5h window is otherwise
                         headroom, not waste
~62% will expire         on pace to strand a large chunk of the subscription
```

At the 5h wall the badge says `5h[cap@04:00]`, never `100%` or `101%`:
the percentage has stopped being a reading and the reset is the useful fact.
`/low-priority` is never inferred from weekly headroom. Its eligibility is
gated per session and absent from both statusline stdin and `/api/oauth/usage`;
only a matching `quotaLimits.lowPriorityOffer` in this session's transcript
allows the notice to name it. The transcript's local-command result then
distinguishes offered from active. The separate lower-priority allowance is
not exposed there either, so this statusline does not manufacture one.

The budget line is the one sentence with three clauses, and each answers a
different question:

```
budget ~9✕5h left · ~6 awake · even 3.8%/win · lands ~52%
        count       awake       ration         prediction
```

`~N awake` is how many of those windows fall in hours this account has, week
after week, actually burned in (`hour_profile`, `mult ≥ 0.25`). It appears
only when it *cuts* the count, and it is there to name the denominator beside
it: `even` divides by the awake windows when the clause is present and by all
of them when it is not. A ration you can only hit by not sleeping is not a
ration. At zero awake windows both clauses go and the landing stands alone.
Row 2 is unchanged — it carries the landing, and falls back to the ration
using the same denominator the long form would.

## Requests

None. The best request is the one we never make.

- Claude Code passes `rate_limits` (5h/7d) on every render. They are news only
  when the session's API time has moved since its last render; otherwise an
  idle session is repeating itself. News wins outright, a fall included, and
  is published to `usage.cache` for every session, container and ccpace. A
  repeat may raise a number, never lower it. Changed pairs are logged as
  `source:"stdin"` samples (>=60 s apart).
- Per-model limits, extra usage and limit resets come from the reading Claude
  Code keeps in `.claude.json` when someone runs `/usage`. One background pass
  a minute per account adopts it; a render never opens that file. Grants are
  read, never redeemed.
- Identity and plan come from the login on disk.
- Age is shown, not hidden: `~2h` past 30 minutes. No projection is built on a
  per-model number older than an hour. A window that has ended reads empty.
- Locks guard local work only. The worst a lost one can cost is doing the same
  work twice.

## Words

Lowercase, terse, plain: `caps`, `dry`, `unused`, `expires`, `spend it`,
`go heavier`, `go op`. No exclamation marks except the pressure sigil. Numbers
first, verbs second, adjectives never. `,` joins facts, `·` joins
clauses, `;` joins voices. No em dash on the line: a cell wide, it reads
as a minus beside `-`/`+` and says less than `·`.
