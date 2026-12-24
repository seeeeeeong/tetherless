#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "$0")/sandbox.sh"

readonly INSTALLED="$DAEMON_DIR/tetherless"
readonly PLIST="$WORK/Library/LaunchDaemons/io.github.seeeeeeong.tetherless.plist"

create_daemon_stubs() {
  stub chown <<<'exit 0'
  stub install <<'STUB'
arguments=()
while (($#)); do
  case $1 in
    -o | -g) shift ;;
    *) arguments+=("$1") ;;
  esac
  shift
done
exec /usr/bin/install "${arguments[@]}"
STUB
  stub launchctl <<'STUB'
service=$(cat "$WORK/service" 2>/dev/null)
case $1 in
  print) kill -0 "$service" 2>/dev/null ;;
  bootout) kill "$service" 2>/dev/null ;;
  bootstrap)
    XDG_CONFIG_HOME="$WORK/Library/Application Support" \
      bash "$DAEMON_DIR/tetherless" watch >>"$WORK/log" 2>&1 &
    echo $! >"$WORK/service"
    ;;
esac
STUB
}

is_on() {
  [[ $(cat "$WORK/dns") == "$TUNNEL_DNS" ]]
}

is_off() {
  [[ $(cat "$WORK/dns") == "$ORIGINAL_DNS" ]]
}

is_outdated() {
  ! cmp -s "$WORK/tetherless" "$INSTALLED"
}

refuses() {
  local report
  report=$(run_cli auto 2>&1) && fail "$1"
  [[ $report == *"no answer from the phone"* ]] || fail "$1, got: $report"
  echo "ok: $1"
}

succeeds() {
  local report
  report=$(run_cli auto 2>&1) || fail "$1, got: $report"
  [[ $report == *"$2"* ]] || fail "$1, got: $report"
  ! is_outdated || fail "$1, but the installed service is still outdated"
  echo "ok: $1"
}

clean_up() {
  local service
  service=$(cat "$WORK/service" 2>/dev/null || true)
  if [[ -n $service ]]; then
    kill "$service" 2>/dev/null || true
    while kill -0 "$service" 2>/dev/null; do sleep 0.1; done
  fi
  rm -rf "$WORK"
}
trap clean_up EXIT

create_stubs
create_daemon_stubs
install_cli
mkdir -p "$(dirname "$PLIST")"

: >"$CONFIG/config"
leave
app ""
refuses "needs the phone the first time"
[[ ! -e $PLIST && ! -e $INSTALLED ]] || fail "installs nothing without the phone"
echo "ok: installs nothing without the phone"

join "$PHONE" ANDROID_METERED
app "$PHONE_ID"
succeeds "installs and turns on with the phone" "on and automatic"
eventually "routes traffic through the phone" is_on

echo "# outdated" >>"$INSTALLED"
app ""
refuses "asks to open the app while on the hotspot"
is_on || fail "keeps blocking plain tethering when it refuses"
echo "ok: keeps blocking plain tethering when it refuses"

leave
eventually "turns off away from the hotspot" is_off
succeeds "updates away from the phone" "updated"
join "$PHONE" ANDROID_METERED
app "$PHONE_ID"
eventually "still knows the phone after the update" is_on
