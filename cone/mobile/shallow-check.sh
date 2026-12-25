#!/usr/bin/env bash
# The fork stays shallow (cone-buzz-infra Slice 43 decision 2, criterion 2):
# every path that differs from the upstream tag in cone/mobile/UPSTREAM — in
# HEAD or in the working tree — is under cone/mobile/ or is the workflow below.
# Never a committed change to an upstream file: rebranding happens in a
# build's working copy and is put back (cone/mobile/rebrand.sh).
#
#   cone/mobile/shallow-check.sh        (from anywhere in the repository)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

# Only the mobile workflow may change outside cone/mobile/.
ALLOWED='^(cone/mobile/.*|\.github/workflows/cone-mobile\.yml)$'

die() { echo "cone-mobile-shallow-check: $*" >&2; exit 1; }

base="$(tr -d '[:space:]' < cone/mobile/UPSTREAM)"
[[ "$base" =~ ^mobile-v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-rc\.[0-9]+)?$ ]] || die "cone/mobile/UPSTREAM holds '$base', not an upstream mobile tag mobile-vX.Y.Z[-rc.N]"
tag="refs/tags/$base"
git rev-parse --verify --quiet "$tag^{commit}" >/dev/null || die "$base is not a tag here (git fetch upstream tag $base --no-tags)"
# A failing diff must not be hidden by a later successful status.
committed="$(git diff --name-only --no-renames "$tag" HEAD --)" || die "cannot compare with $base"
local_paths="$(git status --porcelain --no-renames --untracked-files=all | cut -c4-)" || die "cannot inspect local changes"
paths="$(printf '%s\n' "$committed" "$local_paths" | sed -e '/^$/d' -e 's/^"\(.*\)"$/\1/' | LC_ALL=C sort -u)" || die "cannot list changed paths"
# A grep exit code of 1 means every path was allowed.
bad="$(printf '%s\n' "$paths" | LC_ALL=C grep -Ev "$ALLOWED|^$")" || { [[ $? == 1 ]] || exit 1; }
[[ -z "$bad" ]] || { printf 'cone-mobile-shallow-check: outside cone/mobile/ and the mobile workflow:\n%s\n' "$bad" >&2; exit 1; }
echo "cone-mobile-shallow-check: ok ($(printf '%s\n' "$paths" | grep -c . || true) path(s) differ from $base, all Cone's)"
