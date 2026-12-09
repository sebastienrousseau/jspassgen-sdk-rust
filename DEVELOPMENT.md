<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Development

## Toolchain

- Rust from `mise.toml` (1.100.1 locally); the floor is `rust-version`
  1.85 and CI builds and tests on 1.85.0 and stable.
  `.cargo/config.toml` makes the resolver pick dependency versions 1.85
  can build.
- `mise install` provides every other tool the gates call, at the
  versions CI runs: cargo-llvm-cov 0.9.1 (with `llvm-tools-preview`),
  cargo-deny 0.20.2, rust-code-analysis-cli 0.0.25, cargo-semver-checks
  0.52.0, cargo-fuzz 0.13.2, Python 3.14.4 for the complexity script,
  and for the docs Node.js (markdownlint-cli2 through `npx`), codespell
  2.4.3 and reuse 6.3.0; also cargo-audit 0.23.0 for `make audit`, and
  uv, which installs codespell and reuse. Node.js is 24.23.0 where the
  Docs lint job uses 22, because npm 10 ignores the `min-release-age`
  setting. `make fuzz` also needs rustup's nightly toolchain, unpinned
  as in CI.

## Gates

| Target | What it checks | CI job |
| :--- | :--- | :--- |
| `make fmt-check` | rustfmt | Format and lint |
| `make lint` | clippy pedantic, `-D warnings`, cognitive 15 and 60 lines | Format and lint |
| `make doc` | rustdoc with warnings denied | Format and lint |
| `make build`, `make test` | every target; unit, statistical, README and doc tests | Build and tests (Linux stable and 1.85.0, macOS, Windows) |
| `make coverage` | 100% lines and regions of `src/` | Coverage |
| `make deny` | RustSec advisories, licences, bans, sources, for the crate and for the fuzz workspace | Dependency policy |
| `make complexity` | cyclomatic 10, cognitive 15, Halstead difficulty 30, 60 lines per function, 500 lines per file, every tracked `.rs` | Complexity ceilings |
| `make versions`, `make package-check` | version restatements, package allow-list | Versions and package contents |
| `make semver` | no breaking change to the public API since the last `v*` tag (cargo-semver-checks) | API compatibility with the last tag |
| `make audit` | RustSec advisories, and unmaintained, unsound or yanked crates, in `Cargo.lock` and `fuzz/Cargo.lock` (cargo-audit) | none: CI reads the advisories of both lockfiles with `make deny` |
| `make fuzz` | cargo-fuzz on `random_int` for 60 s, nightly | Fuzz |
| `make docs-lint` | markdownlint, codespell, reuse | Docs lint |

`make check` runs every gate but `semver`, `audit`, `fuzz` and
`docs-lint`, in order.

`make deny` checks the crate's graph against `deny.toml`, then the fuzz
workspace (`fuzz/Cargo.lock`, a workspace of its own) against
`fuzz/deny.toml`, with all four checks. `fuzz/deny.toml` is `deny.toml`
plus two allowances that fit only the unpublished harness:
libfuzzer-sys may carry LLVM's NCSA licence, and an unpublished crate
may have no licence and a path dependency without a version (the
harness's `jspassgen = { path = ".." }`). Keeping them out of
`deny.toml` means the published crate never gets them.
`scripts/check-fuzz-deny.py` runs first and fails if the two files
differ in anything else.

`make semver` builds the public API of the working tree and of the last
`v*` tag (`git describe`) and compares them. Cargo counts every `0.0.x`
step as a major release, which would let any change through, so the
gate checks the step as a minor release: a change Cargo's SemVer rules
call breaking (a public item removed, a signature changed) fails, and an
addition that breaks nothing passes. With no `v*` tag, as in a shallow
clone, it passes and says so. It stays out of `make check` because the
release workflow runs that on the tagged commit, where the last tag is
the commit itself; the API job runs it wherever CI runs. The job
installs Rust 1.100.1 rather than stable, since cargo-semver-checks
reads the rustdoc JSON of the Rust releases it was built for.

## Tests

- `src/random/tests.rs` drives `random_int` with scripted 32-bit words,
  so the rejection path is tested exactly: which words are rejected,
  which are kept, and how many are read.
- `tests/uniformity.rs` runs chi-square tests on `OsRandom` with a
  critical value a correct sampler exceeds with probability below 1e-6,
  and one test that requires a modulo sampler to fail the same check.
- `tests/contract/mod.rs` states the contract of `random_int` on
  arbitrary input (`max`, then the byte stream the source replays) and
  checks the result and the bytes read against a reference computed in
  `u64` from the definition. `tests/random_int_contract.rs` runs it on
  every edge of `max` and of the rejection threshold, on stable.
- `fuzz/fuzz_targets/random_int.rs` runs the same contract under
  cargo-fuzz (libFuzzer) on generated input: `make fuzz`, nightly
  only, and the Fuzz CI job.
- The Rust blocks in `README.md` run as doctests.

## Not here yet

The suite standard (jspassgen ADR 0001, section 5) also asks for these;
each arrives when it has something to work on:

| Item | Arrives with |
| :--- | :--- |
| `conformance/` and `ci/core.ref` | jspassgen's conformance kit |
| `examples/`, `benches/` (criterion) | the generators |
| More cargo-fuzz targets | the first input parser (configuration, templates) |
| `.github/demo.tape` and `.github/demo.gif` | an example with output worth showing |
| Rendered manual and its deploy workflow | the generators' user documentation |
| SBOM | not scheduled yet |

## Release model

`.github/workflows/release.yml` releases a pushed `v<version>` tag.
Versions advance by `0.0.1`, in lockstep with the jspassgen suite; the
first release is the suite's first lockstep version, 0.0.22.

1. On `feat/v<version>`: move the version in `Cargo.toml` and its
   restatements (`make versions`), and date the `CHANGELOG.md` heading.
   Merge the release pull request into `main` once CI is green.
2. Tag `main` with a signed annotated tag, check it with
   `git verify-tag v<version>` (`KEYS.asc`) and
   `scripts/verify-release-tag v<version>`, and push it:
   `git tag -s v<version> -m "jspassgen-sdk-rust v<version>"`.
3. The `check` job runs `scripts/verify-release-tag`, which refuses a
   tag that is not annotated, not signed, not on the checked-out commit,
   or whose message or version does not match `Cargo.toml`. It runs
   `make check` (`cargo deny` covers the RustSec advisories), builds the
   `.crate` with `cargo package` and writes `SHA256SUMS`. CI cannot
   verify the signature itself; step 2 does.
4. The `publish-crate` job waits for a maintainer to approve the
   `crates-io` environment, gets a short-lived token through crates.io
   trusted publishing (`rust-lang/crates-io-auth-action`), and runs
   `cargo publish`; no crates.io token is stored. A version already on
   crates.io is skipped. The job then checks that crates.io serves the
   `.crate` whose checksum is in `SHA256SUMS`.
5. The `github-release` job drafts the GitHub release
   `jspassgen-sdk-rust <version>` with the `.crate` and `SHA256SUMS`. The
   maintainer writes the Highlights and publishes the draft.

crates.io accepts trusted publishing only for a crate that already
exists, so the first version is published by hand: from the tagged
commit, `cargo publish --locked` with an API token, then on crates.io
add the trusted publisher (this repository, `release.yml`, environment
`crates-io`), then push the tag. The workflow skips the publish, still
compares checksums (a mismatch from a different local cargo is only a
warning), and drafts the release. From the next version on, the
workflow publishes.
