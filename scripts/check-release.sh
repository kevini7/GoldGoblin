#!/usr/bin/env bash
set -euo pipefail
tag=${1:?Specify a version tag}
[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-beta[1-9][0-9]*)?$ ]] || {
    echo 'Expected vX.Y.Z or vX.Y.Z-betaN' >&2
    exit 1
}
commit=$(git rev-parse --verify "refs/tags/$tag^{commit}")
if [[ $tag != *-beta* ]]; then
    # A merged feature tip is an ancestor but may omit other changes on main.
    git rev-list --first-parent refs/remotes/origin/main | grep -Fx "$commit" >/dev/null || {
        echo 'Stable releases require a commit on the first-parent history of main.' >&2
        exit 1
    }
fi
