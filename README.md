# qBittorrent for Homebrew

Builds the qBittorrent **desktop app** from the [upstream GitHub release tag](https://github.com/qbittorrent/qBittorrent/tags) for **Apple Silicon on macOS Golden Gate (27) or newer**. This is a third-party tap, not the official DMG or a headless (`-nox`) build. Homebrew core's [`qbittorrent-cli`](https://formulae.brew.sh/formula/qbittorrent-cli) controls an existing client; the [GUI cask](https://formulae.brew.sh/cask/qbittorrent) is disabled on macOS.

## Install and run

With the Xcode Command Line Tools and native arm64 Homebrew installed, replace `OWNER` with the GitHub owner of the published `homebrew-qbittorrent` repository:

```sh
brew tap OWNER/qbittorrent
brew trust --formula OWNER/qbittorrent/qbittorrent
brew install --formula OWNER/qbittorrent/qbittorrent
brew test OWNER/qbittorrent/qbittorrent
```

Run `qbittorrent` from Terminal, or launch the bundle directly:

```sh
open "$(brew --prefix OWNER/qbittorrent/qbittorrent)/qbittorrent.app"
```

The bundle uses Homebrew's Qt plugins and libraries. Leave it in the Homebrew prefix; use a Finder alias if desired. Installation does not replace anything in `/Applications`. If switching from the cask, quit the existing app first: both builds use the same per-user profile.

## Release build hardening

The formula uses Homebrew Clang to compile qBittorrent and its bundled code, but links the system C++ runtime. LLVM is a build-only dependency. Both C and C++ use strong stack protection and zero-initialization of otherwise uninitialized automatic variables. C++ uses C++26 and libc++'s fast hardening mode for bounds and other precondition checks.

The build requests `_FORTIFY_SOURCE=3`. On the macOS 27.2 SDK, Darwin maps this to level 2: an optimized C `memcpy` with a known destination size and a runtime length emitted `__memcpy_chk` at levels 2 and 3, but not at level 0. The same C++ probe emitted an unchecked copy at all three levels because the SDK excludes C++ from its `<string.h>` fortify wrappers. libc++ hardening is separate; it does not add checks to raw `memcpy` calls.

The arm64 Mach-O executable is position-independent by default. These settings do not rebuild Homebrew dependencies such as Qt or libtorrent, and the release build does not include sanitizer runtimes.

## Continuous integration

Pull requests, pushes to `main`, and manual runs of **Build and test qBittorrent** run Homebrew's `brew test-bot` against the checked-out tap. The workflow checks tap syntax, builds the formula, and tests the bottled app using the formula's offscreen `--version` test. Download the bottle and its JSON metadata from the run's `bottles_arm64_golden_gate` artifact. CI does not publish a release or modify the formula.

The workflow follows [Homebrew's tap guide](https://docs.brew.sh/How-to-Create-and-Maintain-a-Tap) and [`brew tap-new` test template](https://github.com/Homebrew/brew/blob/7.0.20/.github/workflows/tap-new-tests.yml), using GitHub's [`xcode-27` arm64 runner](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md) to build on the minimum supported macOS. Unlike [qBittorrent's upstream macOS CI](https://github.com/qbittorrent/qBittorrent/blob/release-5.3.1/.github/workflows/ci_macos.yaml), this tests the tap's Homebrew dependencies and packaging, not a standalone DMG.

## Publish a new qBittorrent release

This tap uses **GitHub Releases** for bottles, the default for [`brew tap-new`](https://docs.brew.sh/How-to-Create-and-Maintain-a-Tap#creating-a-tap). Put both workflows on the tap's default `main` branch before the first release. Repository rules must allow the publishing workflow's `GITHUB_TOKEN` to create releases and push the formula and bottle commits to `main`; the PR build only needs read access.

1. **Open a version-bump PR against `main`.** Update the GitHub source archive URL and SHA-256 in `Formula/qbittorrent.rb`, or use `brew bump-formula-pr --url=… --sha256=… OWNER/qbittorrent/qbittorrent`. Remove any formula `revision` on an upstream version bump. Leave the `bottle do` block to Homebrew.
2. **Review the PR and wait for its build to pass.** Keep the PR open; do **not** merge it with GitHub's merge button or create a release by hand. Copy the reviewed PR **head** commit SHA (not the synthetic merge SHA). You can retrieve it with `gh pr view PR_NUMBER --json headRefOid --jq .headRefOid`.
3. **Publish the tested bottle.** In **Actions → brew pr-pull → Run workflow**, select `main`, then enter the PR number and full head SHA. Equivalently, from the tap checkout:

   ```sh
   gh workflow run publish.yml --ref main -f pull_request=PR_NUMBER -f head_sha=REVIEWED_HEAD_SHA
   ```

   `brew pr-pull` applies the PR, retrieves its bottle from `tests.yml`, and publishes it to the tap's GitHub Release tagged `qbittorrent-<pkg_version>`. The workflow attests the bottle and pushes the formula with its generated bottle URL and checksum to `main`. If the PR head changes, review the new commit and wait for its CI before dispatching again. Use the publisher only for formula releases; merge documentation-only PRs normally.
4. **Verify the release.** On a matching Mac, run `brew update` and `brew fetch --force-bottle OWNER/qbittorrent/qbittorrent` to check that Homebrew downloads the published bottle. Users can then install or upgrade normally.

## Develop locally (before publishing)

From the root of this checkout, register the working tree under a local tap name. This uses a symlink, so Homebrew sees edits without a push or commit:

```sh
mkdir -p "$(brew --repository)/Library/Taps/local"
ln -s "$PWD" "$(brew --repository)/Library/Taps/local/homebrew-qbittorrent"
brew trust --formula local/qbittorrent/qbittorrent
brew install --build-from-source local/qbittorrent/qbittorrent
brew test local/qbittorrent/qbittorrent
```
