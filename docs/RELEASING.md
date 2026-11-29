# Releasing

1. In a pull request, set `version` in [`version.go`](../version.go) and fill in its section in
   [`CHANGELOG.md`](../CHANGELOG.md), with the date: `## 0.1.0 - 2026-01-31`.
2. Sync Dune Docker (`scripts/sync-to-selfhost.sh <checkout>`), naming the version in that commit.
3. Once the pull request is merged, tag `main` and push the tag:

   ```bash
   git switch main && git pull
   scripts/release.sh check v0.1.0
   git tag -a v0.1.0 -m "Dune Voice Relay 0.1.0"
   git push origin v0.1.0
   ```

4. The [Release workflow](../.github/workflows/release.yml) checks the tag, builds and tests the
   image, pushes it to `ghcr.io/dunedocker-app/dune-voice-relay:<version>`, attests it and the files,
   and opens a **draft** release.
5. Read the draft, tick **Set as a pre-release** if it hasn't been tested in the game, and publish.

The image is pushed before the draft is reviewed. If the draft is wrong, delete it and the package
version, and release a new patch version instead of moving the tag.

## Version numbers

While below 1.0:

- **Minor** (0.1 to 0.2): server owners or players have to do something, such as restart the
  Director or update the client. Any wire protocol or token format change is at least this.
- **Patch** (0.1.0 to 0.1.1): only the relay needs to restart.

The relay's version is separate from the shim's; the changelog's compatibility table says which
shims work.

## One-time setup

- A ruleset that stops `v*` tags being moved or deleted.
- **Settings → General → Releases:** turn on release immutability.
- After the first release, make the package public (a new package can start out private).
