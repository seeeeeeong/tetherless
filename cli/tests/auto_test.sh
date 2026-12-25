#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "$0")/sandbox.sh"

readonly INSTALLED="$DAEMON_DIR/tetherless"
readonly PLIST="$WORK/Library/LaunchDaemons/io.github.seeeeeeong.tetherless.plist"
readonly MENU_PLIST="$WORK/home/Library/LaunchAgents/io.github.seeeeeeong.tetherless.menu.plist"
readonly MENU_APP="$WORK/share/tetherless/Tetherless.app"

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
case "$1 $2" in
  "print gui/"*) test -e "$WORK/menu" ;;
  "bootout gui/"*) rm "$WORK/menu" 2>/dev/null ;;
  "bootstrap gui/"*) echo "$3" >>"$WORK/menu" ;;
  "print "*) kill -0 "$service" 2>/dev/null ;;
  "bootout "*) kill "$service" 2>/dev/null ;;
  "bootstrap "*)
    XDG_CONFIG_HOME="$WORK/Library/Application Support" PATH="$DAEMON_DIR:$PATH" \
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
  ! cmp -s "$WORK/bin/tetherless" "$INSTALLED"
}

shows_the_menu() {
  [[ $(cat "$WORK/menu" 2>/dev/null) == "$MENU_PLIST" ]] &&
    grep -q "<string>$MENU_APP/Contents/MacOS/Tetherless</string>" "$MENU_PLIST"
}

has_no_menu() {
  [[ ! -e $MENU_PLIST && ! -e $WORK/menu ]]
}

copies_bundled_sing_box() {
  cmp -s "$WORK/share/tetherless/sing-box" "$DAEMON_DIR/sing-box"
}

leaves_nothing() {
  [[ ! -e $PLIST && ! -e $DAEMON_DIR ]] && has_no_menu
}

refuses() {
  local report
  report=$(run_cli "$2" 2>&1) && fail "$1"
  [[ $report == *"$3"* ]] || fail "$1, got: $report"
  echo "ok: $1"
}

replies() {
  local report
  report=$(run_cli "$2" 2>&1) || fail "$1, got: $report"
  [[ $report == *"$3"* ]] || fail "$1, got: $report"
  echo "ok: $1"
}

succeeds() {
  replies "$1" auto "$2"
  ! is_outdated || fail "$1, but the installed service is still outdated"
}

holds() {
  "$2" || fail "$1"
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
refuses "needs the phone the first time" auto "no answer from the phone"
[[ ! -e $PLIST && ! -e $INSTALLED ]] || fail "installs nothing without the phone"
echo "ok: installs nothing without the phone"

join "$PHONE" ANDROID_METERED
app "$PHONE_ID"
mv "$WORK/bin/sing-box" "$WORK/sing-box"
refuses "says that sing-box is missing" auto "sing-box not found"
mkdir -p "$WORK/share/tetherless"
mv "$WORK/sing-box" "$WORK/share/tetherless/sing-box"
succeeds "turns on with the sing-box that comes with it" "on and automatic"
holds "copies that sing-box" copies_bundled_sing_box
run_cli manual >/dev/null
mv "$WORK/share/tetherless/sing-box" "$WORK/bin/sing-box"
succeeds "installs and turns on with the phone" "on and automatic"
eventually "routes traffic through the phone" is_on
holds "works without the menu bar app" has_no_menu

replies "pauses" pause "paused"
is_off || fail "is off right after pausing"
echo "ok: is off right after pausing"
replies "says that it is paused" status "tetherless resume"
replies "resumes" resume "resumed"
eventually "turns on again after resuming" is_on
replies "pauses again" pause "paused"
replies "resumes with on" on "on"
is_on || fail "is on right after on"
echo "ok: is on right after on"

mkdir -p "$MENU_APP/Contents/MacOS"
stub sw_vers <<<'echo 13.7.8'
succeeds "turns on where the menu bar app cannot run" "on and automatic"
holds "leaves the menu bar app out there" has_no_menu
stub sw_vers <<<'echo 14.0'
run_cli pause >/dev/null
succeeds "turns on again when it was paused" "on and automatic"
holds "puts the app in the menu bar" shows_the_menu
succeeds "installs over a running menu bar app" "on and automatic"
holds "keeps one app in the menu bar" shows_the_menu

rm -rf "$DAEMON_DIR/control"
refuses "asks for the update before pausing" pause "tetherless auto"
refuses "asks for the update before resuming" resume "tetherless auto"

echo "# outdated" >>"$INSTALLED"
app ""
refuses "asks to open the app while on the hotspot" auto "no answer from the phone"
is_on || fail "keeps blocking plain tethering when it refuses"
echo "ok: keeps blocking plain tethering when it refuses"

leave
eventually "turns off away from the hotspot" is_off
succeeds "updates away from the phone" "updated"
join "$PHONE" ANDROID_METERED
app "$PHONE_ID"
eventually "still knows the phone after the update" is_on

replies "goes back to manual" manual "manual"
is_off || fail "is off in manual mode"
holds "leaves nothing behind" leaves_nothing
