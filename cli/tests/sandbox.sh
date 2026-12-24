#!/usr/bin/env bash
set -euo pipefail

WORK=$(mktemp -d)
CLI=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tetherless
readonly WORK CLI
readonly CONFIG="$WORK/config/tetherless"
readonly RUN="$CONFIG/run"
readonly DAEMON_DIR="$WORK/Library/Application Support/tetherless"
readonly PHONE=192.0.2.1
readonly PHONE_ID=00000000-0000-4000-8000-000000000001
readonly TUNNEL_DNS=172.19.0.2
readonly ORIGINAL_DNS=203.0.113.53
readonly PAUSED="$DAEMON_DIR/control/paused"
export WORK DAEMON_DIR PHONE TUNNEL_DNS PAUSED

stub() {
  { echo '#!/usr/bin/env bash'; cat; } >"$WORK/$1.new"
  chmod +x "$WORK/$1.new"
  mv "$WORK/$1.new" "$WORK/bin/$1"
}

create_stubs() {
  mkdir -p "$WORK/bin"
  local name
  for name in route netstat dscacheutil killall pgrep; do stub "$name" <<<'exit 0'; done
  stub nohup <<<'exit 125'
  stub uname <<<'echo Darwin'
  stub sw_vers <<<'echo 26.1'
  stub sudo <<'STUB'
[[ $1 == -v ]] || exec "$@"
STUB
  stub ps <<'STUB'
kill -0 "$2" 2>/dev/null && echo sing-box
STUB
  stub ipconfig <<'STUB'
cat "$WORK/$1"
STUB
  stub nc <<'STUB'
reply=$(cat "$WORK/reply")
[[ $1 != -z ]] || exec test -n "$reply"
read -r command
echo "$command" >>"$WORK/requests"
[[ -n $reply ]] || exit 1
[[ $command == status ]] && reply="running 1080 0"
echo "$reply"
STUB
  stub stat <<<'echo tester'
  stub id <<<'echo 501'
  stub launchctl <<'STUB'
echo "$*" >>"$WORK/notifications"
STUB
  stub curl <<'STUB'
[[ $* == *--socks5-hostname* ]] && exec test -e "$WORK/cellular"
exec test -e "$WORK/internet"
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

install_cli() {
  mkdir -p "$CONFIG" "$RUN"
  sed -e "s|\([=\"]\)/Library/|\1$WORK/Library/|g" -e 's/WATCH_SECONDS=3/WATCH_SECONDS=0.2/' \
    -e 's/.EUID -eq 0/1 -eq 1/' "$CLI" >"$WORK/bin/tetherless"
  echo "PHONE_ID=$PHONE_ID" >"$CONFIG/config"
  echo "$ORIGINAL_DNS" >"$WORK/dns"
  : >"$WORK/requests"
  : >"$WORK/notifications"
  : >"$WORK/log"
  mkdir -p "$WORK/home"
}

run_cli() {
  HOME="$WORK/home" XDG_CONFIG_HOME="$WORK/config" PATH="$WORK/bin:/usr/bin:/bin" bash "$WORK/bin/tetherless" "$1"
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
