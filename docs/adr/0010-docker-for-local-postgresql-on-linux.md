# ADR 0010: Docker runs the local PostgreSQL on Linux

- Status: accepted (owner decision 2026-12-28)
- Date: 2026-12-28
- Extends: ADR 0006 and ADR 0008

## Context

The owner also develops on a Linux machine. Apple `container` does not exist there, so `dev`, `test`, `verify`, and the `db:` tasks failed. `scripts/checkout-lock` used `shlock`, which Linux does not have, so `build` waited for a lock that nobody held.

## Decision

1. `scripts/db.sh` uses Apple `container` when it is installed, else Docker. The Mac keeps its behaviour. An installed tool that does not work is a failure, not a reason to use the other one. The telemetry project has the same rule.
2. The names, labels, limits, volumes, clean-up, and commands are the same with both tools. A few functions in `scripts/db.sh` hold the differences.
3. `scripts/checkout-lock` takes a kernel lock (`flock`) through Python, which `scripts/db.sh` already needs. It works on macOS and Linux, and no stale lock can stay.
4. The byte-identical rule of ADR 0008 stays: `scripts/db.sh` and its tests are the files that spot-price (PR 219) and mastofeed (PR 39) merged.

## Alternatives

- Docker on both machines: one tool, but the owner does not want Docker on the Mac (ADR 0006).
- A PostgreSQL server on the Linux machine: no container tool, but another isolation and clean-up model.

## Consequences

- A change of `scripts/db.sh` needs a test with both tools.

## Cost of reversal

Low. Development tooling only; no production data depends on it.
