#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "$0")/sandbox.sh"

tunnel=

clean_up() {
  [[ -z $tunnel ]] || kill "$tunnel" 2>/dev/null || true
  rm -rf "$WORK"
}
trap clean_up EXIT

finds() {
  local problem=$1 fix=${2:-} report
  report=$(run_cli doctor) && fail "doctor should fail on: $problem"
  [[ $report == *"FAIL  $problem"* && $report == *"fix: $fix"* ]] || fail "doctor should find: $problem, got: $report"
  echo "ok: finds '$problem'"
}

passes() {
  local report
  report=$(run_cli doctor) || fail "$1, got: $report"
  [[ $report != *FAIL* && $report == *"everything works"* ]] || fail "$1, got: $report"
  echo "ok: $1"
}

create_stubs
install_cli
leave
app ""

finds "connected to Wi-Fi"
join "$PHONE" "ordinary Wi-Fi"
finds "the Wi-Fi is an Android hotspot"
join "$PHONE" ANDROID_METERED
finds "the app is running on the phone"
app "$PHONE_ID"
finds "the phone has mobile data"
touch "$WORK/cellular"
stub pgrep <<<'echo 4711'
finds "no other sing-box is running" "run: tetherless off, then tetherless on"
stub pgrep <<<'exit 0'
finds "the tunnel is on"
sleep 60 &
tunnel=$!
echo "$tunnel" >"$RUN/sing-box.pid"
finds "names are looked up through the tunnel"
echo "$TUNNEL_DNS" >"$WORK/dns"
finds "this computer reaches the internet"
touch "$WORK/internet"
passes "passes in manual mode"

mkdir -p "$DAEMON_DIR/run" "$WORK/Library/LaunchDaemons"
touch "$WORK/Library/LaunchDaemons/io.github.seeeeeeong.tetherless.plist"
cp "$RUN/sing-box.pid" "$DAEMON_DIR/run/"
echo "PHONE_ID=another" >"$DAEMON_DIR/config"
echo old >"$DAEMON_DIR/tetherless"
finds "automatic mode is up to date"
cp "$WORK/bin/tetherless" "$DAEMON_DIR/tetherless"
finds "this is the phone saved for automatic mode"
cp "$CONFIG/config" "$DAEMON_DIR/config"
mkdir -p "${PAUSED%/*}"
touch "$PAUSED"
finds "automatic mode is not paused"
rm "$PAUSED"
stub pgrep <<<'echo 4711'
finds "no other sing-box is running" "run: tetherless auto"
stub pgrep <<<'exit 0'
passes "passes in automatic mode"
