#!/usr/bin/env bash
set -euo pipefail

readonly TAG=$1 APP_ARCHIVE=$2
readonly REPO_URL=https://github.com/seeeeeeong/tetherless
readonly TAP_REPO=git@github.com:seeeeeeong/homebrew-tap.git
HERE=$(cd "$(dirname "$0")" && pwd)
readonly HERE

source_url="$REPO_URL/archive/refs/tags/$TAG.tar.gz"
app_url="$REPO_URL/releases/download/$TAG/$(basename "$APP_ARCHIVE")"
workdir=$(mktemp -d)
curl -fsSL -o "$workdir/source.tar.gz" "$source_url"
git clone --depth 1 "$TAP_REPO" "$workdir/tap"
"$HERE/render.sh" "$source_url" "$workdir/source.tar.gz" "$app_url" "$APP_ARCHIVE" >"$workdir/tap/Formula/tetherless.rb"
cd "$workdir/tap"
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git add Formula/tetherless.rb
git diff --cached --quiet && exit 0
git commit -m "tetherless ${TAG#v}"
git push origin HEAD
