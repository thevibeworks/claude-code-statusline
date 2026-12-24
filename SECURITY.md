# Security

This script makes no network request and uses no token. It opens Claude Code's
credentials file for the account id and plan name, checks that a login is
there, and never writes the file. It has no analytics, telemetry or endpoints.
Verify that claim, it's one file: there is no `curl`, `wget` or URL to an API
in `statusline.sh`, and a test fails if one appears.

## What to report

- Any path by which this script could use, copy or send a token, or make a
  network request
- Command injection via statusline stdin (Claude Code feeds it JSON that
  includes untrusted strings like branch names and paths)
- install.sh integrity issues

## How to report

Open a [private security advisory](https://github.com/thevibeworks/claude-code-statusline/security/advisories/new)
on GitHub. If that's not possible, open a regular issue saying only
"security issue, need a private channel" — do not include details.

Expect an acknowledgment within a week. This is a maintained side project,
not a company with an on-call rotation; critical token-leak reports get
fixed fast, everything else gets triaged honestly.

## Known trade-offs (not vulnerabilities)

- `curl | bash` install is offered for convenience; the paranoid path
  (clone, read, copy) is documented in the README and is four lines.
- `--debug` keeps a local, owner-only log (1 MiB, one backup). It holds
  the rendered rows and stdin as JSON for replay, with the session name,
  `cwd`, the transcript path, `workspace`/`worktree` and any
  `*_dir`/`*_path`/`url` field masked, and paths under your home written as
  `~/`. No API response body, and no email, name, account or org id, is
  written to it.
