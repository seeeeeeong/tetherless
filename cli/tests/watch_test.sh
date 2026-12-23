#!/usr/bin/env bash
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
WORK=$(mktemp -d)
readonly HERE WORK
export WORK
readonly CONFIG="$WORK/config/tetherless"
readonly RUN="$CONFIG/run"
readonly PHONE=192.0.2.1
readonly OTHER_PHONE=198.51.100.1
readonly PHONE_ID=00000000-0000-4000-8000-000000000001
readonly OTHER_ID=00000000-0000-4000-8000-000000000002
readonly TUNNEL_DNS=172.19.0.2
readonly ORIGINAL_DNS=203.0.113.53
watcher=
dead=

stub() {
  { echo '#!/usr/bin/env bash'; cat; } >"$WORK/bin/$1"
  chmod +x "$WORK/bin/$1"
}

create_stubs() {
  mkdir -p "$WORK/bin"
  local name
  for name in route netstat dscacheutil killall pgrep; do stub "$name" <<<'exit 0'; done
  stub nohup <<<'exit 125'
  stub uname <<<'echo Darwin'
  stub sudo <<'STUB'
exec "$@"
STUB
  stub ps <<'STUB'
kill -0 "$2" 2>/dev/null && echo sing-box
STUB
  stub ipconfig <<'STUB'
cat "$WORK/$1"
STUB
  stub nc <<'STUB'
read -r command
echo "$command" >>"$WORK/requests"
cat "$WORK/reply"
STUB
  stub sing-box <<'STUB'
[[ $1 == check ]] || exec sleep 60
STUB
  stub networksetup <<'STUB'
case $1 in
  -listallhardwareports) printf 'Hardware Port: Wi-Fi\nDevice: en0\n' ;;
  -listnetworkserviceorder) printf '(1) Wi-Fi\n(Hardware Port: Wi-Fi, Device: en0)\n' ;;
  -getdnsservers) cat "$WORK/dns" ;;
  -setdnsservers) echo "$3" >"$WORK/dns" ;;
esac
STUB
}

join() {
  echo "$1" >"$WORK/getoption"
  echo "$2" >"$WORK/getpacket"
}

leave() {
  : >"$WORK/getoption"
  : >"$WORK/getpacket"
}

app() {
  echo "$1" >"$WORK/reply"
}

start_watcher() {
  XDG_CONFIG_HOME="$WORK/config" PATH="$WORK/bin:/usr/bin:/bin" \
    bash "$WORK/tetherless" watch >>"$WORK/log" 2>&1 &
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

fail() {
  echo "FAIL: $1" >&2
  cat "$WORK/log" >&2
  exit 1
}

eventually() {
  local deadline=$((SECONDS + 10))
  until "$2"; do
    ((SECONDS < deadline)) || fail "$1"
    sleep 0.1
  done
  echo "ok: $1"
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
mkdir -p "$CONFIG"
echo "PHONE_ID=$PHONE_ID" >"$CONFIG/config"
sed -e "s|/Library/|$WORK/Library/|g" -e 's/WATCH_SECONDS=3/WATCH_SECONDS=0.2/' -e 's/.EUID -eq 0/1 -eq 1/' \
  "$HERE/../tetherless" >"$WORK/tetherless"
echo "$ORIGINAL_DNS" >"$WORK/dns"
: >"$WORK/requests"
: >"$WORK/log"

app "$PHONE_ID"
join "$PHONE" "ordinary Wi-Fi"
start_watcher
stays "ignores networks that are not an Android hotspot" is_off
[[ ! -s $WORK/requests ]] || fail "sends nothing to ordinary networks"
echo "ok: sends nothing to ordinary networks"

app "$OTHER_ID"
join "$PHONE" ANDROID_METERED
stays "ignores another phone running the app" is_off

app "$PHONE_ID"
eventually "turns on when the phone answers" is_on

app ""
stays "keeps blocking plain tethering after the app stops" is_on

leave
eventually "turns off when the hotspot is gone" is_off

app "$PHONE_ID"
join "$PHONE" ANDROID_METERED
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
