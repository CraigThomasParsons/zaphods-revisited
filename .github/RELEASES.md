# Walkthrough builds

Open **Actions → Walkthrough**, select a successful run and scroll to **Artifacts**. Download **desktop** for the three ZIPs and SHA-256 checksums or **review-views** for five fresh screenshots. Compare those images with the ones on the base branch to check visual changes. The job checks that the images were saved. A person still needs to judge what looks right.

Pull requests, pushes to main and manual runs test and build without publishing. The workflow uses the test suite selected by `tools/build.sh`, checks the packaged files and starts the exported Linux game headlessly. Windows and macOS still need hands-on testing. Desktop artifacts expire after seven days and screenshots after fourteen.

To reproduce locally on Linux, install the tools in [the contributor guide](../CONTRIBUTING.md), Xvfb, xauth and Mesa. Run `tools/build.sh` followed by `tools/check-release.sh`. See `dist/views` for the images.

## Publish a release

1. Review the PR and confirm the version in `game/project.godot` is new. Merge through GitHub.
2. Check the successful run on main and try the packages.
3. When ready to publish, tag the reviewed main commit with the project version prefixed by v. For example, for version 0.2.0 run `git fetch origin main`, verify `git log -1 origin/main`, then run `git tag v0.2.0 origin/main` and `git push origin v0.2.0`. Only push the tag once.

The tag triggers another build and publishes a GitHub Release with the three verified ZIPs and checksums. The workflow rejects mismatched versions and commits outside main’s history. Restrict creation of v* tags to trusted maintainers in repository settings. Never expose publishing credentials to pull request jobs.

## Optional itch.io mirror

Create and configure the [itch.io project](../ITCH.md) first. Under GitHub **Settings → Secrets and variables → Actions**, add the repository secret `BUTLER_API_KEY` using [itch.io’s authentication guide](https://itch.io/docs/butler/login.html). Then add the repository variable `ITCH_TARGET` with the actual account and slug, such as `myaccount/zaphods-revisited`. Leave it unset to skip mirroring.

After each successful tag release, the mirror uploads the same downloads to the windows, osx and linux channels. Review and publish the itch.io page yourself. If an upload fails, correct the settings and retry only the failed job.
