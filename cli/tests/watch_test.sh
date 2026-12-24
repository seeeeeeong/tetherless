#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "$0")/sandbox.sh"

readonly OTHER_PHONE=198.51.100.1
readonly OTHER_ID=00000000-0000-4000-8000-000000000002
watcher=
dead=
expected=

start_watcher() {
  XDG_CONFIG_HOME="$WORK/config" PATH="$WORK/bin:/usr/bin:/bin" \
    bash "$WORK/bin/tetherless" watch >>"$WORK/log" 2>&1 &
  watcher=$!
}

tunnel_pid() {
  cat "$RUN/sing-box.pid" 2>/dev/null || true
}

is_on() {
  [[ $(cat "$WORK/dns") == "$TUNNEL_DNS" && -n $(tunnel_pid) ]] && kill -0 "$(tunnel_pid)"
}

is_off() {
  [[ $(cat "$WORK/dns") == "$ORIGINAL_DNS" && -z $(tunnel_pid) ]]
}

is_on_at_new_address() {
  is_on && [[ $(cat "$RUN/phone") == "$OTHER_PHONE" ]]
}

is_restarted() {
  is_on && [[ $(tunnel_pid) != "$dead" ]]
}

is_notified_once() {
  [[ $(wc -l <"$WORK/notifications") -eq 1 ]]
}

knows_the_app_is_back() {
  grep -q 'the app is back' "$WORK/log"
}

has_expected_state() {
  [[ $(cat "$RUN/state" 2>/dev/null) == "$expected" ]]
}

reports() {
  expected=$1
  eventually "reports $1" has_expected_state
}

has_no_state() {
  [[ ! -e $RUN/state ]]
}

stays() {
  for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
    "$2" || fail "$1"
    sleep 0.1
  done
  echo "ok: $1"
}

clean_up() {
  [[ -z $watcher ]] || kill "$watcher" 2>/dev/null || true
  [[ -z $(tunnel_pid) ]] || kill "$(tunnel_pid)" 2>/dev/null || true
  wait 2>/dev/null || true
  rm -rf "$WORK"
}
trap clean_up EXIT

create_stubs
install_cli

app "$PHONE_ID"
leave
start_watcher
reports no-wifi
join "$PHONE" "ordinary Wi-Fi"
reports other-network
stays "ignores networks that are not an Android hotspot" is_off
[[ ! -s $WORK/requests ]] || fail "sends nothing to ordinary networks"
echo "ok: sends nothing to ordinary networks"

app ""
join "$PHONE" ANDROID_METERED
reports app-closed
app "$OTHER_ID"
reports other-phone
stays "ignores another phone running the app" is_off
stub pgrep <<<'echo 1'
reports other-tunnel
app "$PHONE_ID"
stays "leaves another sing-box alone" is_off
stub pgrep <<<'exit 0'

eventually "turns on when the phone answers" is_on
reports on

app ""
stays "keeps blocking plain tethering after the app stops" is_on
eventually "tells the user that the app stopped" is_notified_once
stays "tells the user only once" is_notified_once
reports blocked
app "$PHONE_ID"
eventually "continues when the app is back" knows_the_app_is_back
reports on

mkdir -p "${PAUSED%/*}"
touch "$PAUSED"
eventually "turns off when it is paused" is_off
reports paused
stays "stays off while it is paused" is_off
rm "$PAUSED"
eventually "turns on again when it is resumed" is_on
reports on
ln -s "$WORK/nowhere" "$PAUSED"
eventually "takes a link for a pause without following it" is_off
rm "$PAUSED"
eventually "turns on again without the link" is_on

leave
eventually "turns off when the hotspot is gone" is_off
reports no-wifi

stub nc <<<'while echo endless; do sleep 0.05; done'
join "$PHONE" ANDROID_METERED
reports other-phone
echo "ok: is not held up by an endless answer"
create_stubs
app "$PHONE_ID"
eventually "turns on again after rejoining" is_on
join "$OTHER_PHONE" ANDROID_METERED
eventually "follows the phone to a new address" is_on_at_new_address

dead=$(tunnel_pid)
kill "$dead"
eventually "restarts sing-box when it dies" is_restarted

kill -9 "$watcher" "$(tunnel_pid)"
wait "$watcher" 2>/dev/null || true
leave
start_watcher
eventually "restores DNS after a crash or reboot" is_off

join "$PHONE" ANDROID_METERED
eventually "turns on before the shutdown check" is_on
kill "$watcher"
eventually "restores everything when it is stopped" is_off
eventually "leaves no state behind" has_no_state
