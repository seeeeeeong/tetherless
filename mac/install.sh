#!/usr/bin/env bash
set -euo pipefail

REPO_DIR=$(cd "$(dirname "$0")/.." && pwd)
readonly REPO_DIR
readonly PROPERTIES="$REPO_DIR/tetherless.properties"
readonly CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/tetherless"
readonly BIN_DIR="$HOME/bin"

die() {
  echo "install: $*" >&2
  exit 1
}

property() {
  local value
  value=$(sed -n "s/^$1=//p" "$PROPERTIES")
  [[ -n $value ]] || die "$PROPERTIES is missing $1"
  echo "$value"
}

[[ -f $PROPERTIES ]] || die "create $PROPERTIES from tetherless.properties.example first"
command -v sing-box >/dev/null || die "sing-box not found. Run: brew install sing-box"

mkdir -p "$CONFIG_DIR" "$BIN_DIR"
umask 077
printf 'PROXY_PORT=%s\nPROXY_USERNAME=%s\nPROXY_PASSWORD=%s\n' \
  "$(property proxy.port)" "$(property proxy.username)" "$(property proxy.password)" >"$CONFIG_DIR/proxy.env"
ln -sf "$REPO_DIR/mac/fold" "$BIN_DIR/fold"

echo "installed: $BIN_DIR/fold, $CONFIG_DIR/proxy.env"
case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *) echo "add $BIN_DIR to PATH to run fold" ;;
esac
