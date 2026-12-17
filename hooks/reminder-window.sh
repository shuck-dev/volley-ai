#!/usr/bin/env bash
# The window for reminder hooks. Josh, 2026-12-17: "for reminder hooks 1h is default".
export reminder_window_minutes=60

stamp_is_fresh() {
  [ -n "$(find "$1" -mmin -"$reminder_window_minutes" 2>/dev/null)" ]
}
