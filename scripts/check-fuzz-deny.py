#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0 OR MIT
"""Keep fuzz/deny.toml the crate's cargo-deny policy plus two allowances.

The fuzz workspace has a policy of its own so that its allowances (the
libfuzzer-sys NCSA licence, the unpublished harness's missing licence
and path dependency) never reach the published crate. This fails if
fuzz/deny.toml differs from deny.toml in anything but FUZZ_ONLY, so the
two policies cannot drift apart. Part of `make deny`.
"""
import sys
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FUZZ_ONLY = {
    "licenses": {
        "exceptions": [{"crate": "libfuzzer-sys", "allow": ["NCSA"]}],
        "private": {"ignore": True},
    },
    "bans": {"allow-wildcard-paths": True},
}


def merged(base, extra):
    """Return base with extra added: tables merge, lists append."""
    out = dict(base)
    for key, value in extra.items():
        current = out.get(key)
        if isinstance(value, dict) and isinstance(current, dict):
            out[key] = merged(current, value)
        elif isinstance(value, list) and isinstance(current, list):
            out[key] = current + value
        else:
            out[key] = value
    return out


def load(name):
    with open(ROOT / name, "rb") as handle:
        return tomllib.load(handle)


def main():
    expected = merged(load("deny.toml"), FUZZ_ONLY)
    actual = load("fuzz/deny.toml")
    if actual != expected:
        print("check-fuzz-deny: fuzz/deny.toml must be deny.toml plus the"
              " fuzz-only allowances in scripts/check-fuzz-deny.py",
              file=sys.stderr)
        print(f"  expected: {expected}\n  actual:   {actual}", file=sys.stderr)
        return 1
    print("check-fuzz-deny: fuzz/deny.toml is deny.toml plus the fuzz-only"
          " allowances")
    return 0


if __name__ == "__main__":
    sys.exit(main())
