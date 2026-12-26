#!/usr/bin/env bash
set -euo pipefail

[[ ${CI:-} == true ]] || {
  echo "this test changes the network of the whole Mac, so it only runs in CI" >&2
  exit 1
}

HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../.." && pwd)
WORK=$(mktemp -d)
INTERFACE=$(route -n get default | awk '/interface:/ { print $2 }')
MENU="gui/$(id -u)/io.github.seeeeeeong.tetherless.menu"
readonly HERE ROOT WORK INTERFACE MENU
readonly ARTIFACTS="$HERE/artifacts"
readonly SERVICE_DIR="/Library/Application Support/tetherless"
readonly PHONE=192.0.2.1
readonly PHONE_ID=00000000-0000-4000-8000-000000000001
readonly TUNNEL_DNS=172.19.0.2
readonly FORMULA=seeeeeeong/tap/tetherless
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ENV_HINTS=1
phone=

fail() {
  echo "FAIL: $1" >&2
  for log in "$SERVICE_DIR/watch.log" "$SERVICE_DIR/run/sing-box.log" "$WORK/phone.log"; do
    echo "--- $log" >&2
    sudo tail -n 30 "$log" >&2 || true
  done
  exit 1
}

check() {
  "${@:2}" || fail "$1"
  echo "ok: $1"
}

eventually() {
  local deadline=$((SECONDS + 30))
  until "${@:2}"; do
    ((SECONDS < deadline)) || fail "$1"
    sleep 0.5
  done
  echo "ok: $1"
}

create_wifi() {
  mkdir "$WORK/wifi"
  cat >"$WORK/wifi/networksetup" <<STUB
#!/bin/bash
[[ \$1 == -listallhardwareports ]] || exec /usr/sbin/networksetup "\$@"
printf 'Hardware Port: Wi-Fi\nDevice: $INTERFACE\n'
STUB
  cat >"$WORK/wifi/ipconfig" <<STUB
#!/bin/bash
[[ -e "$WORK/hotspot" ]] || exit 0
case \$1 in
  getoption) echo $PHONE ;;
  getpacket) echo "vendor_specific (opaque): ANDROID_METERED" ;;
esac
STUB
  chmod 755 "$WORK" "$WORK/wifi" "$WORK"/wifi/*
  sudo install -d -o root -g wheel -m 755 "$SERVICE_DIR"
  sudo install -o root -g wheel -m 755 "$WORK"/wifi/* "$SERVICE_DIR"
  sudo ifconfig lo0 alias "$PHONE"
  touch "$WORK/hotspot"
}

install_last_release() {
  brew install "$FORMULA"
}

install_this_version() {
  local version source app
  version=$("$ROOT/cli/tetherless" version | cut -d ' ' -f 2)
  source="$WORK/tetherless-$version.tar.gz"
  app="$ROOT/macos/build/Tetherless-macos.zip"
  git -C "$ROOT" archive --prefix=tetherless/ -o "$source" HEAD
  "$ROOT/packaging/homebrew/render.sh" "file://$source" "$source" "file://$app" "$app" \
    >"$(brew --repository "${FORMULA%/*}")/Formula/tetherless.rb"
  brew reinstall "$FORMULA"
  brew test "$FORMULA"
}

start_app() {
  python3 "$HERE/fake_phone.py" --address "$PHONE" --interface "$INTERFACE" --id "$PHONE_ID" --log "$WORK/phone.log" &
  phone=$!
}

stop_app() {
  kill "$phone"
  wait "$phone" 2>/dev/null || true
}

dns_servers() {
  local service
  service=$(networksetup -listnetworkserviceorder | grep -B 1 "Device: $INTERFACE)" | sed -n 's/^([0-9]*) //p')
  networksetup -getdnsservers "$service"
}

reports() {
  [[ $(cat "$SERVICE_DIR/run/state" 2>/dev/null) == "$1" ]]
}

requests() {
  grep -c '^example\.com:443$' "$WORK/phone.log" || true
}

all_requests() {
  cat "$WORK/phone.log" 2>/dev/null | wc -l
}

opens_page() {
  curl -fsS -m 10 -o /dev/null https://example.com
}

cannot_open_page() {
  ! curl -s -m 5 -o /dev/null https://example.com
}

uses_phone() {
  local before
  before=$(requests)
  opens_page && (($(requests) > before))
}

skips_phone() {
  local before
  before=$(all_requests)
  opens_page && (($(all_requests) == before))
}

shows_menu() {
  [[ $(launchctl print "$MENU" 2>/dev/null) == *"state = running"* ]]
}

leave_older_tunnel() {
  local run="$HOME/.config/tetherless/run"
  mkdir -p "$run"
  sudo install -o "$(id -un)" -m 600 "$SERVICE_DIR/run/sing-box.json" "$run/"
  echo "$TUNNEL_DNS" >"$run/dns-servers"
  sudo sh -c "trap '' HUP; '$SERVICE_DIR/sing-box' run -c '$run/sing-box.json' >'$WORK/older.log' 2>&1 & echo \$! >'$run/sing-box.pid'"
}

names_other_tunnel() {
  [[ $(tetherless doctor) == *"FAIL  no other sing-box is running"* ]]
}

leaves_nothing() {
  [[ ! -e $SERVICE_DIR && ! -e /Library/LaunchDaemons/io.github.seeeeeeong.tetherless.plist ]] &&
    ! compgen -G "$HOME/Library/LaunchAgents/io.github.seeeeeeong.*" >/dev/null &&
    ! pgrep -f 'sing-box run' >/dev/null && ! shows_menu
}

take_picture() {
  screencapture -x "$ARTIFACTS/$1.png" || echo "no picture of $1"
}

take_pictures() {
  mkdir -p "$ARTIFACTS"
  take_picture desktop
  osascript -e 'tell application "System Events" to tell process "Tetherless" to click menu bar item 1 of menu bar 2' ||
    echo "could not open the panel"
  sleep 3
  take_picture panel
}

clean_up() {
  [[ -z $phone ]] || kill "$phone" 2>/dev/null || true
  tetherless manual >/dev/null 2>&1 || true
}
trap clean_up EXIT

create_wifi
install_last_release
export PATH="$WORK/wifi:$PATH"
dns_before=$(dns_servers)
start_app
sleep 1

check "goes out directly at first" opens_page
check "the last release turns it on" tetherless auto
eventually "sends traffic through the phone with the last release" uses_phone
install_this_version
check "installs this version over the last release" cmp "$ROOT/cli/tetherless" "$(command -v tetherless)"
check "keeps sending traffic through the phone" uses_phone
check "auto updates automatic mode" tetherless auto
check "reports that it is on" reports on
eventually "sends traffic through the phone" uses_phone
check "doctor finds nothing wrong" tetherless doctor
eventually "shows the menu bar app" shows_menu
take_pictures

check "pauses" tetherless pause
eventually "reports that it is paused" reports paused
check "goes out directly while paused" skips_phone
check "resumes" tetherless resume
eventually "turns on again" reports on
eventually "sends traffic through the phone again" uses_phone

stop_app
eventually "reports that the app stopped" reports blocked
check "blocks traffic instead of tethering" cannot_open_page
start_app
eventually "continues when the app is back" reports on
eventually "sends traffic through the phone after the break" uses_phone

rm "$WORK/hotspot"
eventually "reports that the hotspot is gone" reports no-wifi
check "goes out directly away from the hotspot" skips_phone
touch "$WORK/hotspot"
eventually "turns on when the hotspot is back" reports on

leave_older_tunnel
rm "$WORK/hotspot"
eventually "turns off next to a tunnel that an older version left running" reports no-wifi
touch "$WORK/hotspot"
eventually "stays off next to that tunnel" reports other-tunnel
check "doctor names that tunnel" names_other_tunnel
check "auto replaces that tunnel" tetherless auto
eventually "sends traffic through the phone without that tunnel" uses_phone
check "doctor finds nothing wrong without that tunnel" tetherless doctor

check "manual removes automatic mode" tetherless manual
check "leaves nothing behind" leaves_nothing
check "goes out directly in the end" skips_phone
check "restores the DNS servers" test "$(dns_servers)" = "$dns_before"

sudo install -d -o root -g wheel -m 755 "$SERVICE_DIR"
sudo install -o root -g wheel -m 755 "$WORK"/wifi/* "$SERVICE_DIR"
check "turns on without anything left from before" tetherless auto
eventually "sends traffic through the phone from the start" uses_phone
