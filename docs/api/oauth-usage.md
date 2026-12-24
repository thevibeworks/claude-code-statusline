# The usage reading — payload contract

What Claude Code records about the account's plan limits, field by field.
**Nothing in this repo requests it.** Claude Code calls
`GET https://api.anthropic.com/api/oauth/usage` for its own `/usage` screen and
keeps the answer in its state file (`~/.claude.json`, or
`$CLAUDE_CONFIG_DIR/.claude.json`):

```json
"cachedUsageUtilization": {
  "fetchedAtMs": 1798000000000,
  "accountUuid": "<uuid>",
  "utilization": { "...": "the payload below" }
}
```

- Seen in Claude Code 2.1.357 (2026-12-23), after `claude -p "/usage"`. It is
  undocumented: treat a missing or reshaped key as "not reported".
- Check `accountUuid` against the signed-in account before using it. A runner
  can mount one account's credentials over a home other accounts share.
- `utilization_precise` and `percent_precise` ride beside the integers.

Until v0.42 the statusline called this endpoint itself with Claude Code's token
and User-Agent. Do not bring that back. Anthropic
[does not permit](https://code.claude.com/docs/en/legal-and-compliance)
third-party tools to route requests through plan credentials, or
[to misrepresent their identity](https://support.claude.com/en/articles/13189465-log-in-to-your-claude-account)
to its servers, and the polling spent the rate limit that Claude Code's own
`/usage` needs.

## The payload

```json
{
  "five_hour": {
    "utilization": 96.0,
    "resets_at": "2026-07-06T10:59:59.800387+00:00",
    "limit_dollars": null,
    "used_dollars": null,
    "remaining_dollars": null
  },
  "seven_day": {
    "utilization": 65.0,
    "resets_at": "2026-07-08T15:59:59.800406+00:00",
    "limit_dollars": null,
    "used_dollars": null,
    "remaining_dollars": null
  },
  "limits": [
    {
      "kind": "session",
      "group": "session",
      "percent": 96,
      "severity": "critical",
      "resets_at": "2026-07-06T10:59:59.800387+00:00",
      "scope": null,
      "is_active": true
    },
    {
      "kind": "weekly_all",
      "group": "weekly",
      "percent": 65,
      "severity": "normal",
      "resets_at": "2026-07-08T15:59:59.800406+00:00",
      "scope": null,
      "is_active": false
    },
    {
      "kind": "weekly_scoped",
      "group": "weekly",
      "percent": 83,
      "severity": "warning",
      "resets_at": "2026-07-08T15:59:59.800706+00:00",
      "scope": {
        "model": { "id": null, "display_name": "Fable" },
        "surface": null
      },
      "is_active": false
    }
  ],
  "extra_usage": {
    "is_enabled": false,
    "monthly_limit": 20000,
    "used_credits": 0.0,
    "utilization": 0.0,
    "currency": "USD",
    "decimal_places": 2,
    "disabled_reason": "out_of_credits",
    "daily": null,
    "weekly": null
  },
  "spend": {
    "used":  { "amount_minor": 0,     "currency": "USD", "exponent": 2 },
    "limit": { "amount_minor": 20000, "currency": "USD", "exponent": 2 },
    "percent": 0,
    "severity": "normal",
    "enabled": false,
    "disabled_reason": "out_of_credits",
    "cap": { "money": null, "credits": { "amount_minor": 20000, "exponent": 2 } },
    "balance": null,
    "auto_reload": null,
    "disclaimer": "Usage credits cover you when you hit your plan limits. [...]",
    "can_purchase_credits": false,
    "can_toggle": false
  },
  "member_dashboard_available": false,

  "seven_day_opus": null,
  "seven_day_sonnet": null,
  "seven_day_oauth_apps": null,
  "seven_day_cowork": null,
  "seven_day_omelette": null,
  "omelette_promotional": null,
  "tangelo": null,
  "iguana_necktie": null,
  "nimbus_quill": null,
  "cinder_cove": null,
  "amber_ladder": null
}
```

### Field notes

**`five_hour` / `seven_day`** — the two account-wide windows. `utilization`
is a float percentage; `resets_at` is ISO-8601 with microseconds and offset.
The `*_dollars` fields have only been observed `null` on subscription plans.
`five_hour.utilization` has been observed at `101.0` when the session window
binds; it is a server reading, not a bounded progress-bar value. Renderers in
this repository treat any value at or above 100 as `cap` and keep the reset.

**`limits[]`** — the newer, generic limit contract (this is what the
statusline parses first):

| Field | Values observed | Meaning |
|-------|-----------------|---------|
| `kind` | `session`, `weekly_all`, `weekly_scoped` | which limit |
| `group` | `session`, `weekly` | window family |
| `percent` | integer | utilization |
| `severity` | `normal`, `warning`, `critical` | server-side level |
| `resets_at` | ISO-8601 | window end |
| `scope` | `null` or `{model:{id,display_name},surface}` | `weekly_scoped` carries the model, e.g. `display_name: "Fable"`; `id` observed `null` |
| `is_active` | bool | whether this is the currently binding limit |

A `weekly_scoped` limit shares its `resets_at` with `weekly_all` — it is the
same 7-day window, scoped to one model.

**Legacy per-model fields** — `seven_day_opus` / `seven_day_sonnet` used to
carry `{utilization, resets_at}`; since the `limits[]` array appeared they
arrive `null`. Parsers should prefer `limits[]` and keep the old fields only
as a fallback for cached data.

**Reserved fields** — `tangelo`, `iguana_necktie`, `omelette_promotional`,
`nimbus_quill`, `cinder_cove`, `amber_ladder`, `seven_day_oauth_apps`,
`seven_day_cowork`, `seven_day_omelette`: observed only as `null`. Do not
depend on them; listed so a future non-null appearance is recognized as a
contract change.

## Sections that are usually null

claude.ai's Settings > Usage page reads the same serializer, and some sections
are filled only when the client asks. In the one Claude Code reading checked
(2.1.357) they were null. A null or absent section means "not reported", never
"none".

| Section | Contents |
|---------|----------|
| `cedar_ember` | limit-reset grants, below |
| `pace` | `{state, notice, runs_out_at}`: claude.ai's own projection |
| `maple_sundial` | a dollar credit with `limit_dollars`, `daily_limit_dollars`, `ends_at`, `state` |

### `cedar_ember` — limit-reset grants

```json
{
  "eligible": true, "ineligible_reason": null, "at_limit": false,
  "exhausted": [], "next_grant_id": "<id>",
  "weekly_resets_at": "<iso>", "cooldown_until": null, "paused_held": false,
  "event_props": { "surface": "...", "tier": "...", "tenure_bucket": "..." },
  "grants": [{
    "id": "<id>", "label": "Free limit reset", "type": "full",
    "resets_total": 1, "resets_left": 1,
    "starts_at": "<iso>", "ends_at": "<iso>",
    "clears": ["five_hour", "seven_day", "seven_day_overage_included"],
    "percent_used": {"five_hour": 0, "seven_day": 24, "seven_day_overage_included": 13},
    "paused": false, "usable_now": true, "use_requires_limit": false,
    "blocking": [], "arm": null, "unavailable_reason": null,
    "gives_back_weekly": false
  }]
}
```

- A grant is spendable while `resets_left > 0`, `starts_at <= now < ends_at`
  and it is not `paused`. At `ends_at` it is gone, used or not.
- `clears` names the sections a reset zeroes. `seven_day` is the account
  pool. `seven_day_overage_included` matched the model-scoped weekly limit
  (13 vs Fable's 12.8), so this repo draws it under that model's name. That
  is inferred from one capture.
- `percent_used` is what spending the grant now would hand back, per section.
- `usable_now` is the server's verdict. `cooldown_until` is account-wide, so
  spending one grant may lock the others for a while. The capture had it
  null, so its length is unknown.
- In the capture, model-launch grants cleared `five_hour` and the scoped pool
  only, with `gives_back_weekly: true`. That flag probably means the scoped
  pool's share of `seven_day` comes back too. Unverified.
- Redeeming a grant is a separate call the capture does not contain. This
  repo never makes it.
