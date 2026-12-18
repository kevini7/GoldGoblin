#!/usr/bin/env bash
set -euo pipefail
check="$PWD/scripts/check-release.sh"
repo=$(mktemp -d)
trap 'rm -rf "$repo"' EXIT
git init -q -b main "$repo"
cd "$repo"
git config user.name Test
git config user.email test@example.com
git commit -qm base --allow-empty
git update-ref refs/remotes/origin/main HEAD
git switch -qc feature/demo
git commit -qm feature --allow-empty
git tag -a v1.5.0-beta1 -m beta
git tag v1.5.0
bash "$check" v1.5.0-beta1
if bash "$check" v1.5.0; then exit 1; fi
git switch -q main
git merge -q --no-ff feature/demo -m merged
git update-ref refs/remotes/origin/main HEAD
if bash "$check" v1.5.0; then exit 1; fi
git tag -a v1.5.1 -m stable
bash "$check" v1.5.1
