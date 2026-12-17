# shellcheck shell=bash
# Sourced by the reminder hooks so the window and the freshness check live once.

reminder_window_minutes=60

stamp_is_fresh() {
  [ -n "$(find "$1" -mmin -"$reminder_window_minutes" 2>/dev/null)" ]
}
