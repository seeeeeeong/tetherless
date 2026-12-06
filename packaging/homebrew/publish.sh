#!/usr/bin/env bash
set -euo pipefail

readonly TAG=$1
readonly TAP_REPO=git@github.com:seeeeeeong/homebrew-tap.git
HERE=$(cd "$(dirname "$0")" && pwd)
readonly HERE

url="https://github.com/seeeeeeong/tetherless/archive/refs/tags/$TAG.tar.gz"
sha256=$(curl -fsSL "$url" | shasum -a 256 | cut -d ' ' -f 1)
workdir=$(mktemp -d)
git clone --depth 1 "$TAP_REPO" "$workdir"
sed -e "s|@URL@|$url|" -e "s|@SHA256@|$sha256|" "$HERE/tetherless.rb" >"$workdir/Formula/tetherless.rb"
cd "$workdir"
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git add Formula/tetherless.rb
git diff --cached --quiet && exit 0
git commit -m "tetherless ${TAG#v}"
git push origin HEAD
