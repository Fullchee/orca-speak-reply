# Speak Reply for Orca

An Orca plugin that reads the last agent reply aloud. See [README.md](README.md) for use and development commands.

## Ship every change to the running Orca

Never commit a change to `main` or push it: push a branch and open a PR with `gh pr create`. After the PR merges, run `bun run release minor` for a feature or `bun run release patch` for a fix from an up-to-date `main`. The release's version-bump commit and tag are the one direct push to `main`. Skip the release for changes that ship nothing, such as docs or tooling.

The script bumps the version, runs the checks, commits, tags, pushes to `main` and installs the release into Orca. It always approves the install, even when the update asks for more access: the owner approved that once for every release.

## GitHub Actions

`.github/workflows/actions.lock` pins every action to a commit. After changing a `uses:` line, run `GH_TOKEN=$(gh auth token --user Fullchee) gh actions-lock` and commit the lock with it.

## Failure log

### Releasing

- Tag every release `vX.Y.Z` and push the tag: `orca plugin update` reports "up-to-date" for untagged commits on `main`.
