#!/bin/bash
# Install claude-code-statusline into ~/.claude.
#
# Two entry points, one installer:
#   curl -fsSL .../install.sh | bash     # end users: fetch from GitHub
#   make install                        # this checkout: STATUSLINE_SRC=$PWD
#
# Env:
#   STATUSLINE_SRC     install from this directory instead of downloading
#   CLAUDE_CONFIG_DIR  target config dir (default ~/.claude)
#   STATUSLINE_SKILL   0 to skip the usage-insight skill
#   BRANCH             branch to download from (default main)
set -eu

REPO="thevibeworks/claude-code-statusline"
BRANCH="${BRANCH:-main}"
RAW="https://raw.githubusercontent.com/${REPO}/${BRANCH}"
SRC="${STATUSLINE_SRC:-}"
CONFIG_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
DEST="$CONFIG_DIR/statusline.sh"
SETTINGS="$CONFIG_DIR/settings.json"
SKILL_DIR="$CONFIG_DIR/skills/usage-insight"
WITH_SKILL="${STATUSLINE_SKILL:-1}"

RED='\033[31m'; GREEN='\033[32m'; DIM='\033[2m'; RESET='\033[0m'
info() { printf "${GREEN}>>>${RESET} %s\n" "$*"; }
warn() { printf "${RED}>>>${RESET} %s\n" "$*" >&2; }
die() { warn "$@"; exit 1; }

command -v jq >/dev/null 2>&1 || die "jq is required: brew install jq / apt install jq"
[ -n "$SRC" ] || command -v curl >/dev/null 2>&1 || die "curl is required"

# Dotfile managers and shared config dirs symlink these files. A rename over the
# link would leave a private copy here and the shared file on its old version,
# so write where the link points. (No `readlink -f`: older macOS lacks it.)
real_path() { # real_path <file>
    local p="$1" link hops=0
    while [ -L "$p" ]; do
        hops=$((hops + 1))
        [ "$hops" -le 40 ] || die "symlink loop: $1"
        link=$(readlink "$p")
        case "$link" in
        /*) p="$link" ;;
        *) p="$(dirname "$p")/$link" ;;
        esac
    done
    printf '%s' "$p"
}

# One file lands at a time and it lands whole: the statusline runs on every
# render, and a half-written script is a broken prompt for whoever is mid-
# session. Write beside the target, then rename — atomic inside one dir.
fetch() { # fetch <repo-relative-path> <dest>
    local dest tmp
    dest=$(real_path "$2") || exit 1
    tmp="$dest.tmp.$$"
    if [ -n "$SRC" ]; then
        [ -f "$SRC/$1" ] || die "not in $SRC: $1"
        cp -f "$SRC/$1" "$tmp"
    else
        curl -fsSL "${RAW}/$1" -o "$tmp"
    fi
    mv -f "$tmp" "$dest"
}

mkdir -p "$CONFIG_DIR"

# A local install ships whatever is in the tree, including a half-finished
# edit. `bash -n` costs nothing and is the difference between a bad render
# and no statusline at all.
if [ -n "$SRC" ]; then
    bash -n "$SRC/statusline.sh" || die "$SRC/statusline.sh does not parse — not installing"
    info "Installing from $SRC"
else
    info "Downloading statusline.sh"
fi
fetch "statusline.sh" "$DEST"
chmod +x "$DEST"
info "Installed $DEST"

if [ "$WITH_SKILL" = 1 ]; then
    mkdir -p "$SKILL_DIR"
    fetch "skills/usage-insight/SKILL.md" "$SKILL_DIR/SKILL.md"
    info "Installed skill $SKILL_DIR/SKILL.md"
fi

# claude-watch.sh retired in v0.19.0 (superseded by the advisor line and
# claudex's claude.py --watch-usage). Clean up a copy left by old installs.
OLD_WATCH="$CONFIG_DIR/claude-watch.sh"
if [ -f "$OLD_WATCH" ]; then
    rm -f "$OLD_WATCH"
    info "Removed retired $OLD_WATCH"
fi

_tilde='~'
DEST_DISPLAY="${DEST/#$HOME/$_tilde}"

# Keep the flags. A configured statusline usually carries them — `--order`,
# `--debug`, a width — and an installer that rewrites the whole command
# silently reverts the user's setup every time they update.
# But only a command that is exactly ours is rewritten: `bash <path>/
# statusline.sh` plus flags. Anything else — a wrapper, a quoted path,
# another script — is the user's. Cutting flags out of a substring turned a
# `/bin/sh -c '… statusline.sh --debug …'` wrapper into a command with an
# unterminated quote; such a command is left as it is and the edit printed.
ARGS=""
PREV=""
OURS=1
if [ -f "$SETTINGS" ]; then
    PREV=$(jq -r '.statusLine.command // ""' "$SETTINGS" 2>/dev/null || echo "")
fi
ours_re='^bash [^ ]*/statusline\.sh( .*)?$'
if [ -n "$PREV" ]; then
    if [[ "$PREV" =~ $ours_re ]]; then
        ARGS="${BASH_REMATCH[1]}"
    else
        OURS=0
    fi
fi
STATUSLINE_CMD="bash ${DEST_DISPLAY}${ARGS}"

# Does a command we leave alone already run $DEST? Compared word by word —
# split on blanks, quotes and shell operators — so a wrapper around it counts
# and `statusline.sh.bak` does not.
runs_dest() {
    local w rel="${DEST#"$HOME"}"
    local -a words
    read -ra words <<<"$(printf '%s' "$1" | tr "\"';|&()" '       ')"
    for w in ${words[@]+"${words[@]}"}; do
        case "$w" in
        "$DEST" | "$DEST_DISPLAY" | "\$HOME$rel" | "\${HOME}$rel") return 0 ;;
        esac
    done
    return 1
}

if [ "$OURS" = 0 ] && runs_dest "$PREV"; then
    info "statusLine.command already runs $DEST_DISPLAY — nothing to change:"
    info "  $PREV"
elif [ "$OURS" = 0 ]; then
    info "statusLine.command is not a plain 'bash …/statusline.sh' call — left unchanged:"
    info "  $PREV"
    info "It does not run $DEST_DISPLAY. To run it, replace the command in $SETTINGS"
    info "(nothing in the current one — flags, wrapper — is carried over):"
    printf '    "command": "%s"\n' "$STATUSLINE_CMD"
elif [ ! -f "$SETTINGS" ]; then
    info "Creating $SETTINGS"
    cat > "$SETTINGS" << SETTINGSEOF
{
  "statusLine": {
    "type": "command",
    "command": "$STATUSLINE_CMD",
    "padding": 0
  }
}
SETTINGSEOF
    info "  statusLine.command = $STATUSLINE_CMD"
else
    if jq -e '.statusLine' "$SETTINGS" >/dev/null 2>&1; then
        info "statusLine already configured — updating command"
    else
        info "Adding statusLine to $SETTINGS"
    fi
    target=$(real_path "$SETTINGS") || exit 1
    tmp="${target}.tmp.$$"
    jq --arg cmd "$STATUSLINE_CMD" \
       '.statusLine = ((.statusLine // {})
          | .type = "command" | .command = $cmd | .padding = (.padding // 0))' \
       "$SETTINGS" > "$tmp" || die "could not update $SETTINGS (invalid JSON?)"
    mv -f "$tmp" "$target"
    info "  statusLine.command = $STATUSLINE_CMD"
fi

info "Done. Restart Claude Code or send a message to see the statusline."
printf "${DIM}  Docs: https://github.com/${REPO}${RESET}\n"
printf "${DIM}  Official: https://code.claude.com/docs/en/statusline${RESET}\n"
