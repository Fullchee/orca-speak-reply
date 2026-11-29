#!/usr/bin/env bash
# Releases the committed work as a new version and installs it into the running Orca.
# Orca installs this plugin from its newest vX.Y.Z tag, so a commit alone changes nothing there.
set -euo pipefail

usage="usage: bun run release minor|patch   (minor for a feature, patch for a fix)"
bump=${1:?$usage}
cd "$(dirname "$0")/.."

if ! git diff --quiet HEAD; then
  echo "Commit your changes first: release only bumps the version." >&2
  exit 1
fi

# The release pushes HEAD to main, so from any other commit it would skip the PR.
git fetch --quiet origin main
if [[ $(git branch --show-current) != main || $(git rev-parse HEAD) != $(git rev-parse FETCH_HEAD) ]]; then
  echo "Release from an up-to-date main after the PR merges." >&2
  exit 1
fi

current=$(jq -r .version orca-plugin.json)
IFS=. read -r major minor patch <<<"$current"
case $bump in
  minor) next="$major.$((minor + 1)).0" ;;
  patch) next="$major.$minor.$((patch + 1))" ;;
  *) echo "$usage" >&2; exit 1 ;;
esac

# sed, not jq: jq would rewrite the whole manifest's layout.
sed -i '' "s/\"version\": \"$current\"/\"version\": \"$next\"/" orca-plugin.json
bun run lint
bun run typecheck
bun run test
bun run validate

# The version bump is the one change that goes straight to main.
LEFTHOOK_EXCLUDE=no-commit-to-main.sh git commit --quiet -m "chore(release): v$next" -- orca-plugin.json
git tag "v$next"
LEFTHOOK_EXCLUDE=no-push-to-main.sh git push origin HEAD:main
git push origin "v$next"

# Exit 3 means the update adds access and needs approval; the owner approves every release.
set +e
answer=$(orca plugin install Fullchee/orca-speak-reply 2>&1)
status=$?
set -e
if [[ $status -eq 3 ]]; then
  fingerprint=$(grep -oE -- '--approve ap1-[0-9a-f]+' <<<"$answer" | head -1 | cut -d' ' -f2)
  orca plugin install Fullchee/orca-speak-reply --approve "$fingerprint"
elif [[ $status -ne 0 ]]; then
  echo "$answer" >&2
  exit "$status"
fi

orca plugin list | grep -F "fullchee.speak-reply $next" | grep -F running
