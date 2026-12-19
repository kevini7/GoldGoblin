#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(sed -n 's/^## Version: //p' GoldGoblin.toc)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9.-]+)?$ ]] || { echo 'Invalid TOC version'; exit 1; }
if [[ $# -gt 0 && $1 != "v$version" ]]; then
    echo "Expected tag v$version, got $1" >&2
    exit 1
fi
lua_bin=${LUA:-lua5.1}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
zipfile="GoldGoblin-$version.zip"
"$lua_bin" tests/smoke.lua
git archive --format=zip --prefix=GoldGoblin/ -o "$tmp/$zipfile" HEAD -- GoldGoblin.toc README.md Data scripts/starter.py '*.lua' ':!tests'
unzip -q "$tmp/$zipfile" -d "$tmp"
cmp GoldGoblin.toc "$tmp/GoldGoblin/GoldGoblin.toc"
tests="$PWD/tests/smoke.lua"
(cd "$tmp/GoldGoblin" && "$lua_bin" "$tests")
mkdir -p dist
mv "$tmp/$zipfile" "dist/$zipfile"
echo "Verified dist/$zipfile"
