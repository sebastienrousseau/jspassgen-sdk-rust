<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Changelog

All notable changes to this crate are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions move in
`0.0.1` steps, in lockstep with the jspassgen suite.

## [0.0.26] - Unreleased

The suite's fifth lockstep version. The random source is unchanged.

### Added

- The README's Security section links the project's [OpenSSF Best
  Practices entry](https://www.bestpractices.dev/projects/17854), which
  reached the passing level on 2026-12-09.
- `make semver` and the CI job "API compatibility with the last tag"
  compare the public API with the last `v*` tag through
  cargo-semver-checks 0.52.0 and fail on a breaking change. Cargo
  counts every `0.0.x` step as major, which would let any change
  through, so the gate checks the step as a minor release. With no tag
  it passes and says so. `DEVELOPMENT.md` had listed it as not here
  yet; it is not a required status check.
- `make audit` runs cargo-audit 0.23.0 over `Cargo.lock` and
  `fuzz/Cargo.lock`, with warnings (unmaintained, unsound, yanked)
  denied.

### Changed

- Dependabot waits 7 days after a release before it proposes an update
  (`cooldown` `default-days: 7` on every ecosystem in
  `.github/dependabot.yml`), the minimum release age applied to every
  dependency. Security updates are not delayed.
- `make deny`, and so `make check`, the Dependency policy CI job and
  the release gate, also checks the fuzz workspace for RustSec
  advisories, licences, bans and sources; before, an advisory in the
  fuzz harness's dependencies failed only the local `make audit`. It
  uses `fuzz/deny.toml`: the crate's policy plus two allowances that
  fit only the unpublished harness (libfuzzer-sys's NCSA licence; no
  licence and a path dependency without a version in an unpublished
  crate). `scripts/check-fuzz-deny.py` fails if the two policies
  differ in anything else.
- `mise.toml` pins every tool the Makefile calls, at the versions CI
  runs: cargo-llvm-cov 0.9.1 with `llvm-tools-preview`, cargo-deny
  0.20.2, rust-code-analysis-cli 0.0.25, cargo-semver-checks 0.52.0,
  cargo-fuzz 0.13.2, Python 3.14.4, codespell 2.4.3 and reuse 6.3.0,
  plus cargo-audit 0.23.0, uv 0.13.12 (which installs codespell and
  reuse) and Node.js 24.23.0 (CI's Node.js 22 bundles npm 10, which
  ignores `min-release-age`). After `mise install`, `make check`,
  `make semver`, `make audit`, `make fuzz` (with rustup's nightly) and
  `make docs-lint` find every tool they call; before, the codespell
  and reuse shims failed with "no version set" and cargo-audit and
  cargo-fuzz needed `mise x`.
- The version moves to 0.0.26 in `Cargo.toml`, `Cargo.lock`,
  `fuzz/Cargo.lock`, `CITATION.cff`, the bug report form and the README
  install line, in lockstep with the jspassgen suite. The support
  tables list 0.0.26 as in development and keep 0.0.25 as the latest
  release. `CITATION.cff` keeps the 0.0.25 `date-released` until the
  release dates 0.0.26.

### Fixed

- `DEVELOPMENT.md` names Rust 1.100.1 for local work, the toolchain
  `mise.toml` has pinned since 0.0.25, instead of 1.98.1.

## [0.0.25] - 2026-12-08

The suite's fourth lockstep version. The random source is unchanged.

### Changed

- The version moves to 0.0.25 in `Cargo.toml`, `Cargo.lock`,
  `fuzz/Cargo.lock`, `CITATION.cff`, the support tables, the bug report
  form and the README install line, in lockstep with the jspassgen
  suite.
- The workflows' actions move to current releases (Dependabot #11):
  `taiki-e/install-action` 2.90.13, `github/codeql-action` 4.39.5,
  `actions/setup-node` 7.2.0 and `ossf/scorecard-action` 2.6.0, each
  pinned by commit SHA. The crate's dependencies do not move.
- The README logo loads from cloudcdn.pro instead of
  raw.githubusercontent.com, as jspassgen's has since 0.0.25.
- `mise.toml` pins Rust 1.100.1 for local work, the stable release CI
  installs, instead of 1.98.1.

### Fixed

- The release notes' checksums list `SHA256SUMS` itself, so every
  asset attached to a release has its SHA-256 in the notes. The 0.0.23
  and 0.0.24 notes omitted it; the 0.0.24 notes were corrected.

## [0.0.24] - 2026-11-21

The suite's third lockstep version. The random source is unchanged.

### Added

- Releases carry their SLSA build provenance. The release workflow
  attests every release file with `actions/attest-build-provenance`,
  signed through Sigstore and stored as a GitHub attestation, and
  attaches the bundle, listed in the release checksums, as
  `jspassgen-sdk-rust-<version>.intoto.jsonl`. Check a download with
  `gh attestation verify <file> --repo sebastienrousseau/jspassgen-sdk-rust`.
  This answers the OpenSSF Scorecard Signed-Releases check.

### Changed

- The version moves to 0.0.24 in `Cargo.toml`, `Cargo.lock`,
  `fuzz/Cargo.lock`, `CITATION.cff`, the support tables, the bug report
  form and the README install line, in lockstep with the jspassgen
  suite.

## [0.0.23] - 2026-11-20

The suite's second lockstep version. The random source is unchanged.

### Added

- A cargo-fuzz target, `fuzz/fuzz_targets/random_int.rs`, that checks
  `random_int` on generated input against a reference computed from its
  definition: the result is in `[0, max)`, words below `2^32 mod max`
  are rejected, exactly the words up to the kept one are read, `max` 0
  is `InvalidMax` and a failing source fails the draw. `make fuzz` runs
  it on nightly, and so does a new Fuzz CI job.
- `tests/random_int_contract.rs`, the same contract on stable over
  every edge of `max` and of the rejection threshold, in `make test`.
- `.github/CODEOWNERS`: every file is owned by the maintainer, whose
  review the `main` ruleset requires.

### Changed

- The version moves to 0.0.23 in `Cargo.toml`, `Cargo.lock`,
  `CITATION.cff`, the support tables, the bug report form and the
  README install line, in lockstep with the jspassgen suite.

## [0.0.22] - 2026-11-18

The repository scaffold and the random source the port will build on.

### Added

- `RandomSource`, the Rust form of jspassgen's `RandomGeneratorPort`:
  `fill_bytes` and `random_int(max)`, an unbiased draw from `[0, max)` by
  rejection sampling that returns `Error::InvalidMax` for `max` 0.
- `OsRandom`, the operating system's CSPRNG through `getrandom` 0.4.
- `Error` (`InvalidMax`, `Unavailable`).
- Unit tests with scripted draws, chi-square uniformity tests against the
  OS source, and a check that those tests catch a modulo sampler.
- The repository standard: `make check`, CI (format, clippy, tests on
  Linux, macOS and Windows and on Rust 1.85, coverage, cargo-deny,
  complexity, release checks), CodeQL, DCO, docs lint, OpenSSF
  Scorecard, Dependabot, and the community and policy documents.
- A release workflow for `v<version>` tags: `scripts/verify-release-tag`
  refuses a tag that is not annotated and signed, not on the released
  commit, or whose message or version disagrees with `Cargo.toml`; then
  `make check`, `cargo package` and `SHA256SUMS`, a crates.io publish
  through trusted publishing behind the `crates-io` environment
  (skipped for a version already published), and a draft GitHub release
  with the `.crate` and its checksum.

### Changed

- `Cargo.toml` allows publishing to crates.io (`publish = ["crates-io"]`
  instead of `publish = false`), so the release workflow can publish.
