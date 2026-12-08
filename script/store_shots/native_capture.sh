#!/bin/bash
# Raw App Store captures for the native app, from a Debug build installed on a booted simulator.
#   script/store_shots/native_capture.sh <simulator id> <out folder> [phone|pad]
# Each shot relaunches the app with the screenshot switches (SNOWWAY_*, Debug builds only) and waits for it to settle.
# The Track shots use SNOWWAY_DEMO_SEASON (a made-up season, never shared with crews) on a phone with no days of its own.
set -euo pipefail
SIM="$1"; OUT="$2"; KIND="${3:-phone}"
mkdir -p "$OUT"
CREW="${SNOWWAY_CREW:-vuhjpk62}" # the demo crew on production ("Powder Hounds")

xcrun simctl status_bar "$SIM" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 >/dev/null 2>&1 || true

shot() { # name, seconds to wait, then KEY=VALUE switches
  local name="$1" wait="$2"; shift 2
  local env=(SIMCTL_CHILD_SNOWWAY_SKIP_WELCOME=1)
  for kv in "$@"; do env+=("SIMCTL_CHILD_SNOWWAY_$kv"); done
  env "${env[@]}" xcrun simctl launch --terminate-running-process "$SIM" app.snowway >/dev/null
  sleep "$wait"
  xcrun simctl io "$SIM" screenshot "$OUT/$name.png" >/dev/null 2>&1
  echo "$OUT/$name.png"
}

shot powder 9 OPEN=/
shot resort 10 OPEN=/resorts/mt-baker
shot near 10 OPEN=/ski-resorts-near-me
shot plan 12 OPEN=/plan PLAN_WHEN=next-weekend
shot crewdetail 12 OPEN=/crew/$CREW DEMO_CREWS=$CREW # a crew with an upcoming trip
shot logbook 12 OPEN=/ski DEMO_SEASON=1 PLUS=1
shot day 12 OPEN=/ski DEMO_SEASON=1 PLUS=1 DAY=latest
if [ "$KIND" = phone ]; then
  shot daylower 12 OPEN=/ski DEMO_SEASON=1 PLUS=1 DAY=latest SCROLL=day
  shot plus 8 OPEN=/ SHEET=plus
fi
curl -sf "https://snowway.app/og/resorts/mt-baker.png" -o "$OUT/og-baker.png" && echo "$OUT/og-baker.png"
