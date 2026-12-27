# Speak Reply for Orca

Playbook: `~/personal-projects/home/docs/playbooks/orca-plugin.md`. Add lessons that apply to every project of this type there, not here.

An Orca plugin that reads the last agent reply aloud. See [README.md](README.md) for use and development commands.

## Ship every change to the running Orca

After you push a change to `main` and CI passes, run `bun run release minor` for a feature or `bun run release patch` for a fix from an up-to-date `main`. Skip it for changes that ship nothing, such as docs or tooling.

The script bumps the version on a `release/vX.Y.Z` branch, runs the checks and opens a PR set to auto-merge. Once CI passes, it merges, and CI tags `vX.Y.Z` on `main` and publishes a GitHub Release with generated notes. The script waits for the release, then installs it into Orca. It always approves the install, even when the update asks for more access: the owner approved that once for every release.

## GitHub Actions

`.github/workflows/actions.lock` pins every action to a commit. After changing a `uses:` line, run `GH_TOKEN=$(gh auth token --user Fullchee) gh actions-lock` and commit the lock with it.

## Lessons log

### Releasing

- Tag every release `vX.Y.Z` and push the tag: `orca plugin update` reports "up-to-date" for untagged commits on `main`.
