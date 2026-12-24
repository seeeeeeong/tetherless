#!/usr/bin/env bash
set -euo pipefail

readonly SOURCE_URL=$1 SOURCE_ARCHIVE=$2 APP_URL=$3 APP_ARCHIVE=$4

checksum() {
  shasum -a 256 "$1" | cut -d ' ' -f 1
}

sed -e "s|@URL@|$SOURCE_URL|" -e "s|@SHA256@|$(checksum "$SOURCE_ARCHIVE")|" \
  -e "s|@APP_URL@|$APP_URL|" -e "s|@APP_SHA256@|$(checksum "$APP_ARCHIVE")|" \
  "$(dirname "$0")/tetherless.rb"
