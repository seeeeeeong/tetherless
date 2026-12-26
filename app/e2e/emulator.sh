#!/usr/bin/env bash
set -euo pipefail

readonly APK=${1:-app/build/outputs/apk/release/tetherless-release.apk}
readonly PACKAGE=io.github.seeeeeeong.tetherless
readonly ACTIVITY=$PACKAGE/.app.ui.MainActivity
readonly HOTSPOT=192.168.43.1
HERE=$(cd "$(dirname "$0")" && pwd)
readonly ARTIFACTS="$HERE/artifacts"

phone() {
  adb shell "$@"
}

picture() {
  adb exec-out screencap -p >"$ARTIFACTS/$1.png"
}

fail() {
  echo "FAIL: $1"
  picture failure || true
  phone dumpsys connectivity | grep NetworkAgentInfo || true
  phone ip -brief -4 addr
  adb logcat -d -s AndroidRuntime:E
  exit 1
}

within() {
  local deadline=$((SECONDS + $1))
  shift
  until "$@"; do
    ((SECONDS < deadline)) || return 1
    sleep 1
  done
}

eventually() {
  local label=$1
  shift
  within 60 "$@" || fail "$label"
  echo "ok: $label"
}

ask() {
  phone "echo $1 | nc -w 3 $HOTSPOT 1081" 2>/dev/null || true
}

answers() {
  [[ $(ask "$1") =~ $2 ]]
}

has_root() {
  adb root >/dev/null 2>&1 && adb wait-for-device && [[ $(phone id -u) == 0 ]]
}

has_sim_for_data() {
  [[ $(phone settings get global multi_sim_data_call) == [1-9]* ]]
}

switch_airplane_mode_on_and_off() {
  echo "the emulator started without a SIM for data"
  phone cmd connectivity airplane-mode enable
  sleep 3
  phone cmd connectivity airplane-mode disable
}

has_mobile_data() {
  [[ $(phone dumpsys connectivity) =~ MOBILE\[[A-Z0-9_+]*\]\ CONNECTED ]]
}

relays() {
  local greeting='\005\001\000' connect='\005\001\000\003\013example.com\000\120'
  local request='GET / HTTP/1.0\r\nHost: example.com\r\n\r\n'
  [[ $(phone "{ printf '$greeting$connect$request'; sleep 5; } | nc -w 5 $HOTSPOT 1080" | tr -d '\0') == *"Example Domain"* ]]
}

is_closed() {
  [[ -z $(ask status) ]]
}

is_in_background() {
  [[ $(phone dumpsys activity "$ACTIVITY") == *"mStopped=true"* ]]
}

open_app() {
  phone am start -W -n "$ACTIVITY" >/dev/null
}

turn_on_hotspot() {
  phone "ip link add ap0 type dummy && ip addr add $HOTSPOT/24 dev ap0 && ip link set ap0 up"
}

mkdir -p "$ARTIFACTS"
eventually "the emulator accepts root commands" has_root
phone svc wifi disable
phone svc data enable
within 45 has_sim_for_data || switch_airplane_mode_on_and_off
eventually "the phone has mobile data" has_mobile_data

adb install "$APK" >/dev/null
phone pm grant "$PACKAGE" android.permission.POST_NOTIFICATIONS
phone dumpsys deviceidle whitelist "+$PACKAGE" >/dev/null
open_app
sleep 3
picture no-hotspot
turn_on_hotspot
eventually "the app runs after it is opened" answers status '^running 1080 [0-9]+'
eventually "the app has an identifier" answers id '^[0-9a-f-]{36}'
eventually "a request goes out through the app" relays
sleep 3
picture on
phone cmd locale set-app-locales "$PACKAGE" --locales ko-KR
sleep 3
picture on-ko

eventually "the computer can stop it" answers stop '^stopping'
eventually "it is off after that" is_closed
phone input keyevent KEYCODE_HOME
eventually "the app is in the background" is_in_background
open_app
eventually "it runs again when it is opened again" answers status '^running 1080 [0-9]+'
[[ -z $(adb logcat -d -s AndroidRuntime:E | grep "$PACKAGE" || true) ]] || fail "it never crashed"
echo "ok: it never crashed"
