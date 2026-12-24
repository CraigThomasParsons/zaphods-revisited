# Walkthrough builds

Open **Actions → Walkthrough**, select a successful run and scroll to **Artifacts**. Download **desktop** for the three ZIPs and SHA-256 checksums or **review-views** for five fresh screenshots. Compare those images with the ones on the base branch to check visual changes. The job checks that the images were saved. A person still needs to judge what looks right.

Pull requests and ordinary manual runs only test and build. **Every successful new push to main, including a merged PR, publishes a public GitHub release automatically.** The workflow uses the test suite selected by `tools/build.sh`, checks the packaged files and starts the exported Linux game headlessly. Windows and macOS still need hands-on testing. Desktop artifacts expire after seven days and screenshots after fourteen.

To reproduce locally on Linux, install the tools in [the contributor guide](../CONTRIBUTING.md), Xvfb, xauth and Mesa. Run `tools/build.sh` followed by `tools/check-release.sh`. See `dist/views` for the images.

## What happens when you merge

1. GitHub queues merges and chooses the version using the highest stable vX.Y.Z tag. Only the runner’s copy of the Godot project is stamped. No version commits go back to main.
2. Tests, builds and package checks must pass. Each ZIP contains VERSION.txt. The release tag points at the tested commit.
3. GitHub creates the tag and release, generates release notes and attaches Windows, macOS, Linux and SHA256SUMS.txt.
4. When connected, itch.io receives those same published files. Its page visibility remains under your control.

The version in game/project.godot sets a minimum. With v0.1.0 published and a minimum of 0.2.0, the next two releases are v0.2.0 and v0.2.1. Raise the minimum in a PR for a minor or major release. Do not create tags manually. If the latest tag already covers the commit or belongs to divergent history, the workflow only builds. Inspect the version step before retrying a failed release. Never replace a public tag to retry an upload.

## Connect or retry itch.io

The repository variable ITCH_TARGET is the account and project slug from [the project page](https://craigtparsons.itch.io/the-ottawa-zaphods-experience). The maintainer adds BUTLER_API_KEY as a [GitHub Actions repository secret](https://github.com/CraigThomasParsons/zaphods-revisited/settings/secrets/actions/new) using [itch.io’s authentication guide](https://itch.io/docs/butler/login.html). Without the key, the job warns and skips the upload. Clear ITCH_TARGET to disable the mirror.

To upload the latest published ZIPs after connecting, open **Actions → Walkthrough → Run workflow**, choose **main**, check **Upload the latest published GitHub release to itch.io** and run it. This creates no new release. See [itch.io setup](../ITCH.md) for listing copy and manual alternatives.
