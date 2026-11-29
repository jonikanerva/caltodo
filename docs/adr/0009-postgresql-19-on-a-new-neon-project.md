# ADR 0009: The database moves to PostgreSQL 19 in a new Neon project

- Status: accepted
- Date: 2026-11-29

## Context

PostgreSQL 19.0 was released on 2026-11-19. `DOCTRINE.md` P7 keeps infrastructure on its latest stable release, and test and production on the same major version. Production ran PostgreSQL 18.7 in the Neon project `caltodo` (`misty-hill-56882852`, ADR 0007). The owner approved the upgrade on 2026-11-29.

Neon lists PostgreSQL 19 as a supported version, without a preview label. A Neon project has one major version. A major upgrade needs a new project and a data move. The Neon Free plan allows 100 projects and gives each project 100 CU-hours a month, so a second project adds no cost.

The production database uses only the extension `plpgsql`. The data is small (two users on 2026-11-29).

## Decision

1. Create the Neon project `noisy-boat-56267745` (PostgreSQL 19, `aws-eu-central-1`, database `neondb`, role `neondb_owner`, compute 0.25–2 CU like the previous project) in the same organization.
2. Move the data with the `STACK.md` §15 Data move procedure: a fresh copy with `pg_dump` and `pg_restore` 19.0, equal row counts and content checksums, the switch of `DATABASE_URL`, and the checksum check of the source after Railway removes the previous deployment.
3. Rename the old project to `caltodo-18` and the new project to `caltodo`, so `VISION.md` and `STACK.md` keep the name `caltodo` for the live database.
4. Keep `caltodo-18` as the rollback database. The owner decides when to delete it.
5. Test and development use the image `postgres:19.0`, pinned by digest in `mise.toml`.

## Alternatives

- **Stay on PostgreSQL 18.** Supported until 2030. Rejected: P7 keeps infrastructure on the latest stable release, and the owner approved the upgrade.
- **A Neon in-place major upgrade.** Not available: Neon documents a new project and a data move.

## Consequences

- No application code changes. `mise run verify` passes on PostgreSQL 19 without a change.
- The data move has a short interval in which the previous deployment can still write to the old project. The checksum check of the source finds such a write.
- The old project stays until the owner deletes it. It uses no compute while it receives no queries.

## Cost of reversal

Low while `caltodo-18` exists: switch `DATABASE_URL` back and set the test image to `postgres:18.7`. Every write after the switch then needs a copy back. After the deletion of `caltodo-18`, a reversal needs a new PostgreSQL 18 project and a data move.

## Reassessment condition

Reassess at the next PostgreSQL major release, or when Neon offers an in-place major upgrade.
