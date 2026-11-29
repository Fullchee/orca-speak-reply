#!/usr/bin/env bash
# Releases what is on main as a new version and installs it into the running Orca.
# Orca installs this plugin from its newest vX.Y.Z tag, so a commit alone changes nothing there.
# main only changes through PRs with green CI, so the version bump goes through one too, and CI tags and releases it.
set -euo pipefail

usage="usage: bun run release minor|patch   (minor for a feature, patch for a fix)"
bump=${1:?$usage}
cd "$(dirname "$0")/.."
GH_TOKEN=$(gh auth token --user Fullchee)
export GH_TOKEN

if [[ $(git branch --show-current) != main ]]; then
  echo "Release from main: merge your PR, then git switch main && git pull." >&2
  exit 1
fi
if ! git diff --quiet HEAD; then
  echo "Commit or stash your changes first: release ships only what is on main." >&2
  exit 1
fi
git fetch --quiet origin main
if [[ $(git rev-parse HEAD) != $(git rev-parse FETCH_HEAD) ]]; then
  echo "Local main differs from origin/main. Run git pull first." >&2
  exit 1
fi

current=$(jq -r .version orca-plugin.json)
IFS=. read -r major minor patch <<<"$current"
case $bump in
  minor) next="$major.$((minor + 1)).0" ;;
  patch) next="$major.$minor.$((patch + 1))" ;;
  *) echo "$usage" >&2; exit 1 ;;
esac

git switch --quiet -c "release/v$next"
# sed, not jq: jq would rewrite the whole manifest's layout.
sed -i '' "s/\"version\": \"$current\"/\"version\": \"$next\"/" orca-plugin.json
bun run lint
bun run typecheck
bun run test
bun run validate

git commit --quiet -m "chore(release): v$next" -- orca-plugin.json
git push --quiet -u origin "release/v$next"
gh pr create --fill --base main
gh pr merge --auto --squash --delete-branch
git switch --quiet main

echo "Waiting for CI to merge the PR, tag v$next and publish its GitHub Release…"
deadline=$((SECONDS + 900))
until gh release view "v$next" >/dev/null 2>&1; do
  if [[ $(gh pr view "release/v$next" --json state --jq .state) == CLOSED ]] || ((SECONDS > deadline)); then
    echo "v$next was not released. Check the PR: gh pr view release/v$next --web" >&2
    exit 1
  fi
  sleep 15
done
git pull --quiet --ff-only origin main
git branch --quiet -D "release/v$next"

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
gh release view "v$next" --json url --jq .url
