# SPDX-License-Identifier: Apache-2.0 OR MIT
# Local gates. `make check` runs what the CI workflow runs, in order, and
# is the one command that validates a change. `make semver` and `make
# fuzz` run the API and Fuzz CI jobs, `make docs-lint` the Docs lint
# workflow's checks, and `make audit` the RustSec audit of both
# lockfiles. `mise install` provides every tool they call (mise.toml).

CARGO ?= cargo
CLIPPY_FLAGS := -D warnings -W clippy::cognitive_complexity -W clippy::too_many_lines

.PHONY: check fmt fmt-check lint build test coverage doc deny complexity versions package-check semver audit fuzz docs-lint clean

check: fmt-check lint build test coverage doc deny versions package-check complexity

fmt:
	$(CARGO) fmt

fmt-check:
	$(CARGO) fmt --check

lint:
	$(CARGO) clippy --locked --all-targets --all-features -- $(CLIPPY_FLAGS)

build:
	$(CARGO) build --locked --all-targets --all-features

test:
	$(CARGO) test --locked --all-features

# 100% of lines and regions in src/, or the target fails. Needs
# cargo-llvm-cov (`cargo install cargo-llvm-cov --locked`) and the
# llvm-tools-preview component. The unit tests alone reach 100%.
coverage:
	$(CARGO) llvm-cov --locked --all-features --lib --fail-under-lines 100 --fail-under-regions 100

doc:
	RUSTDOCFLAGS="-D warnings" $(CARGO) doc --locked --no-deps --all-features

# The crate against deny.toml, then fuzz/Cargo.lock (a workspace of its
# own) for advisories and sources. Licences and bans stay on the crate:
# the unpublished harness has no licence, libfuzzer-sys adds LLVM's
# NCSA, outside the allow-list, and the harness's path dependency on
# the crate counts as a wildcard. Needs cargo-deny
# (`cargo install cargo-deny --locked`).
deny:
	$(CARGO) deny --locked check
	python3 -I scripts/check-fuzz-deny.py
	$(CARGO) deny --locked --manifest-path fuzz/Cargo.toml --config fuzz/deny.toml check

# Cyclomatic 10, cognitive 15, Halstead difficulty 30 and 60 lines per
# function, 500 lines per file, on every tracked .rs file. Needs
# rust-code-analysis-cli 0.0.25.
complexity:
	python3 -I scripts/complexity-gate.py

versions:
	scripts/verify-release-versions

package-check:
	scripts/check-package.sh

# The public API against the last v* tag (cargo-semver-checks): a
# breaking change fails. Cargo counts every 0.0.x step as a major
# release, which would let any change through, so the release type is
# set to minor. With no v* tag (a shallow clone) there is no baseline;
# the target says so and passes. Not in `check`, since on a release tag
# the last tag is the commit itself: the API CI job runs it instead.
SEMVER_BASELINE = $(shell git describe --tags --abbrev=0 --match 'v*' HEAD 2>/dev/null)

semver:
ifeq ($(SEMVER_BASELINE),)
	@echo "No v* tag yet: the semver gate starts with the first release."
else
	$(CARGO) semver-checks check-release --baseline-rev $(SEMVER_BASELINE) --release-type minor
endif

# RustSec advisories in Cargo.lock and fuzz/Cargo.lock (cargo-audit);
# a warning (unmaintained, unsound, yanked) fails too. CI reads the
# advisories of both lockfiles with `make deny`. Needs the network.
audit:
	$(CARGO) audit --deny warnings
	$(CARGO) audit --deny warnings --file fuzz/Cargo.lock

# Fuzz random_int against its contract (tests/contract) for FUZZ_TIME
# seconds. Needs a nightly toolchain and cargo-fuzz
# (`cargo install cargo-fuzz --locked`); the Fuzz CI job runs it. The
# same contract runs on stable in `make test`. The target is the
# toolchain's host: a prebuilt cargo-fuzz built for musl would otherwise
# default to a static musl target, which the sanitizers reject.
FUZZ_TOOLCHAIN ?= nightly
FUZZ_TIME ?= 60
FUZZ_TARGET = $(shell rustc +$(FUZZ_TOOLCHAIN) -vV | sed -n 's/^host: //p')

fuzz:
	$(CARGO) +$(FUZZ_TOOLCHAIN) fmt --manifest-path fuzz/Cargo.toml --check
	$(CARGO) +$(FUZZ_TOOLCHAIN) clippy --manifest-path fuzz/Cargo.toml --locked --all-targets -- $(CLIPPY_FLAGS) -W clippy::pedantic
	$(CARGO) +$(FUZZ_TOOLCHAIN) fuzz run --target $(FUZZ_TARGET) random_int -- -max_total_time=$(FUZZ_TIME)

# Markdown style, spelling and REUSE: npx, codespell and reuse.
docs-lint:
	npx --yes markdownlint-cli2@0.23.3 "**/*.md"
	codespell
	reuse lint

clean:
	$(CARGO) clean
