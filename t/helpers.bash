#!/bin/bash
# Test helper: sources statusline functions without running the main script.
# Bats tests source this file to get access to all functions.

STATUSLINE_TESTING=1
export STATUSLINE_TESTING

# The host's store is shared with every live session and with ccpace; a test
# must never read or write it. Each test gets its own HOME (bats removes
# BATS_TEST_TMPDIR afterwards), with a .claude dir in it so the script's
# OrbStack fallback — HOME without .claude -> the passwd entry's home — does
# not fire. Tests that pass their own HOME="$tmpdir" without creating
# $tmpdir/.claude would still hit that fallback, so getent answers nothing
# here: the passwd home is the live store.
_test_root="${BATS_TEST_TMPDIR:-$(mktemp -d)}"
HOME="$_test_root/home"
mkdir -p "$HOME/.claude" "$_test_root/bin"
printf '#!/bin/sh\nexit 2\n' > "$_test_root/bin/getent"
chmod +x "$_test_root/bin/getent"
PATH="$_test_root/bin:$PATH"
export HOME PATH
unset CLAUDE_CONFIG_DIR CLAUDE_DATA_DIR CLAUDE_CACHE_DIR DEBUG_LOG
# The script reads its clock once (NOW); sourced functions fall back to
# `date` when it is unset, so each test's clock moves as it always did.
unset NOW

# Integration tests run the real script against isolated tmp dirs, and the
# background pass it leaves behind would race their teardown. Tests that want
# the pass unset this. There is no network to switch off: the script has none.
STATUSLINE_NO_SYNC=1
export STATUSLINE_NO_SYNC

# Account identity must come from each test, not the host: deva exports
# DEVA_AUTH_TAG (and DEVA_AUTH_METHOD/DETAILS, which the pre-v0.18-deva
# fallback also resolves) inside its containers — any of them leaking in
# would add an account chip and rescope cache dirs in every integration run.
unset DEVA_AUTH_TAG DEVA_AUTH_METHOD DEVA_AUTH_DETAILS STATUSLINE_ACCOUNT ACCOUNT_TAG

# A host-level STATUSLINE_DEADMAN=off would silently skip every deadman-chip
# assertion; each test states its own mode.
unset STATUSLINE_DEADMAN

# Trace identity must come from each test too: a test host running under
# `deva --trace` / cctrace (this repo's own dev loop, literally) carries the
# capture env and a live instance registry — leaking either in would put a
# [cctrace:PORT] chip into every integration render.
unset CCTRACE_SERVER_PORT CCTRACE_TRACE_FILE CCTRACE_INSTANCE_ID CCTRACE_DATA_DIR DEVA_TRACE DEVA_TRACE_UI_URL NODE_EXTRA_CA_CERTS

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Color constants (needed by functions)
YELLOW='\033[0;33m'
GREEN='\033[0;32m'
RED='\033[0;31m'
BOLD_RED='\033[1;31m'
DIM='\033[2m'
DIM_GREEN='\033[2;32m'
DIM_RED='\033[2;31m'
DIM_YELLOW='\033[2;33m'
CYAN='\033[0;36m'
DIM_CYAN='\033[2;36m'
REVERSE='\033[7m'
NO_REVERSE='\033[27m'
BOLD='\033[1m'
NO_BOLD='\033[22m'
RESET='\033[0m'

# Threshold constants (must match statusline.sh)
FIVE_HOUR_RECOVERY_SECS=1800
SEVEN_DAY_RECOVERY_SECS=43200
QUOTA_BUMP_NOTICE_SECS=60
SEVEN_DAY_WINDOW_SECS=604800
SEVEN_DAY_YOUNG_SECS=86400
EXTRA_AUTO_UTIL_PCT=50
CACHE_BREAK_MIN_TOKENS=2000
CACHE_BREAK_DROP_PCT=5
CACHE_TTL_DEFAULT="1h"
CACHE_HEAVY_TOKENS=200000
CACHE_GLYPH="≡"
MULT_GLYPH="✕"
LEDGER_BASE_GLYPH="▁"
FORECAST_SCHEMA=2
REST_MULT_MAX=0.25
REST_SLOT_AWAKE_MIN_SECS=9000
WEEK_FUTURE_UNFOLD_MAX=10
SCOPE_STRAND_MIN_PCT=10
SCOPE_MIX_MIN_7D=60
SCOPE_MIX_MIN_SCOPE=5
SCOPE_SAME_WALL_SEC=120
ADVISOR_FLEET_FRESH_SECS=3600
ADVISOR_FLEET_FREE_PCT=40
ADVISOR_EXPIRY_HORIZON_SECS=86400
ADVISOR_SURPLUS_MIN_PCT=30
ADVISOR_UNDERUSE_END_PCT=60
ADVISOR_UNDERUSE_MIN_5H=25
DEBUG_LOG_MAX_BYTES=1048576
USAGE_LOG_MAX_BYTES=33554432
WEEK_CELLS=34
STDIN_LOG_MIN_SECS=60
ADVISOR_MERGE_MIN_COLS=16
SYNC_SECS=60
REBASE_MIN_DROP_PCT=3
USAGE_AGE_MARK_SECS=1800
NOTICE_MAX_AGE_SECS=3600
FIVE_CELLS=5
FIVE_CELL_SECS=3600
WEEK_FUTURE_KEEP=2
WEEK_FUTURE_MIN_HIDE=2
WEEK_CACHE_TTL_SECS=300
STORE_PRUNE_DAYS=7
NOTICE_FLASH_SECS=90
NOTICE_FLASH_MIN_CHARS=16
NOTICE_REBASE_SECS=1800
NOTICE_REBASE_DROP_PCT=10
NOTICE_TAIL_SECS=3600
NOTICE_TAIL_MIN_UNUSED=20
NOTICE_SCOPE_MIN_PCT=70
NOTICE_SCOPE_LEAD_PCT=20
NOTICE_GRANT_WARN_SECS=172800
NOTICE_GRANT_URGENT_SECS=43200
GRANT_REDEEM_AT="claude.ai/settings/usage"
NOTICE_FS=$'\037'
NOTICE_RECS=()

debug_log() {
    :
}

# Source individual functions by extracting them from statusline.sh.
# This is deliberate: we test the actual production code, not copies.
eval "$(awk '
    /^(abbreviate_model_id|get_runtime_model|format_reset_relative|format_reset_absolute|get_reset_seconds|format_duration|should_show_extra|get_cache_health|get_cache_health_cli|infer_cache_ttl_class|build_cache_indicator|get_usage_color|get_seven_day_color|seven_day_elapsed|seven_day_pace|weekend_secs_ahead|claude_state_file|stdin_is_news|mark_stdin_seen|write_file|age_mark_v|settled_usage|advisable_usage|json_object_v|profile_uuid_v|disown_account_dir|adopt_claude_identity|adopt_claude_usage|sync_claude_state|acquire_lock|merge_stdin_rate_limits|rotate_usage_log|build_seven_day_profile|seven_day_forecast|rewrite_exposure_level|abbrev_effort|effort_color|_epoch_from_ts|_fmt_epoch|render_bar|format_money_minor|is_default_1m_family|get_context_limit|is_1m_model|rotate_debug_log|build_display_path|build_trace_url|build_trace_component|delta_flash|delta_flash_part|quota_bump_notice|model_scope_abbrev|build_scoped_quota_display|build_usage_display|build_extra_usage_display|build_user_info|get_user_tier|build_advisor_line|build_advisor_fleet_hint|_seven_day_walk|forecast_pct_per_window|build_deadman_component|log_usage_snapshot|log_stdin_snapshot|detect_session_boundary|last_logged_model|run_usage_report|run_check|run_session_summary|run_week|week_period_start|windows_ahead|week_scan|week_periods|refresh_week_cache|week_cache_cells|prune_store|week_history_cells|five_history_cells|week_dry_slot|ledger_has_past|window_evidence_floor|build_ledger_strip|build_week_strip|build_five_strip|five_period_start|strip_tail|build_week_row|compact_text|plain_text|text_cols_v|cut_cols_v|notice_add|notice_voice_color|notice_highlight|notice_render|notice_first_seen|notice_ranked|notice_pin_line|notice_long_line|notice_flash_line|notice_flash_worth_row|notice_collect|transcript_low_priority_state|_profile_walk|_scoped_walk|scoped_forecast|scoped_profile_name|forecast_usd_per_pct|hour_profile_mults|awake_secs|session_telemetry_json|usage_corpus_files|cat_usage_corpus|usage_corpus_sig|tz_offset_secs|_iso_utc|read_clock|lower_v|ensure_parent_dir|json_int_v|_basename|build_window_tag|notice_new_facts|strip_flash_tokens)\(\)/ { capture=1 }
    capture { print }
    capture && /^}$/ { capture=0 }
' "$SCRIPT_DIR/statusline.sh")"

strip_ansi() {
    printf '%b' "$1" | sed 's/\x1b\[[0-9;]*m//g'
}
