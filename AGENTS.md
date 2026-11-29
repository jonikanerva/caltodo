# Todo - Agent Guide

This repository contains Todo, a web-based todo app that stores tasks in Google Calendar and auto-schedules them into free time slots. Use the documents below for fuller details.

- [DOCTRINE.md](DOCTRINE.md), [VISION.md](VISION.md), and [STACK.md](STACK.md) — the quality doctrine, the product intent, and the stack with its commands and evidence rules. Read them before delivery work. `CLAUDE.md` is the contract for Claude Code.
- [README.md](README.md) — project overview, features, architecture, and local setup instructions.
- [CONTRIBUTING.md](CONTRIBUTING.md) — development workflow, commit expectations, and UI/UX design guidelines.
- [docs/adr/](docs/adr/) — the architecture decisions.

Quick start:

- Install tools and dependencies: `mise trust`, then `mise run setup`
- Create `.env` with the Google OAuth secrets (see `README.md`)
- Develop: `mise run dev`
- Local databases: use only the `mise run` tasks. `dev`, `db:migrate`, and the test tasks start and stop their own PostgreSQL containers: each checkout has its own development database, each test run its own temporary container, and the tasks clean up after ended runs and removed checkouts. Do not start, stop, prune, or delete database containers or volumes with your own `container` or `docker` commands. The tasks start a stopped Apple `container` service themselves. The `container` CLI fails inside a command sandbox, and the task then names the sandbox as the cause; `.claude/settings.json` runs the database tasks outside it for a plain call such as `mise run verify` (no `cd`, pipe, redirect, or `&&` chain).
- Fast check during development: `mise run light` (no network, container, or database)
- Complete local validation: `mise run verify`; it runs once for each version to merge, and `DOCTRINE.md` P6 and P9 state who runs it
- Runtime model: a single web process (`caltodo serve`) handles the API, the action pages, the web app, and the scheduled jobs in-process (no separate worker process)
- Migrations are an explicit start step: `caltodo migrate` runs before `caltodo serve`
- Before committing, run `mise run light` and the tests of the parts that you changed (`STACK.md` §3)
- Keep commits focused: one holistic change per commit; split unrelated or separate fixes into individual commits
