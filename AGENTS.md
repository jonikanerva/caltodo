# AGENTS.md — operating contract for Codex

## Project authority

This project adopts `DOCTRINE.md`. Before delivery work, read `DOCTRINE.md`
and `VISION.md` in full, plus this contract. Read `STACK.md` by section, not
in full: §0, §3, §7, §8, and §13 before delivery work, and each other section
that the task touches. For review and release, also read §14 and §15. Read an
ADR in `docs/adr/` only when it affects the task. The issue or user request
supplies the scope.

`VISION.md` owns product intent. `DOCTRINE.md` owns quality and authority.
`STACK.md` owns technology, commands, and evidence. This contract owns
Codex coordination and Git practice. Surface a contradiction; do not
silently choose the weaker rule.

## Delivery

Use `$project-manager` for end-to-end delivery. A question or an analysis
request does not start delivery. The agent that the owner's request started
is the lead. The lead implements the change with `$implement`. The lead may
give a slice to a contributor. Available roles are `lead_dev`, `consultant`,
and `qa_enforcer`. Use native Codex subagents for delegation. A reviewer runs
`$codereview` in a separate context. Do not start another Codex CLI process
to simulate a subagent.

## Cross-provider routing

The `project-manager` skill holds the routing block, which states the model
of each role. Implementation and consulting run on the build model. Code
review runs on the review model in a separate context. In T3 Code, the lead
starts a role of the other provider with `delegate_task`. Without T3 Code, a
stage that needs the other provider stays pending, and the lead gives the
owner a handoff. Never substitute a model unless the owner grants an
exception for the task. A delegated child loads the contract of its own
host, so the project keeps both `CLAUDE.md` and `AGENTS.md` and both host
trees.

## Verification and release

Use `$FORMAT_CMD`, `$LINT_CMD`, `$BUILD_CMD`, `$TEST_CMD`, and `$VERIFY_CMD`
from `STACK.md → Build & verify commands`. Never invent a successful
command. `DOCTRINE.md` Checks states who runs the full check. A review PASS
covers the reviewed version only. Before merge, confirm that the PR head,
the required checks, and any required review still match. Do not change
repository settings. Follow the release and recovery procedures in
`STACK.md`.

## Git

- Never commit or push to `main`.
- Use `feat|fix|chore|docs/<topic>` branches, lowercase and at most 50
  characters.
- Use an isolated worktree when requested or needed to protect concurrent
  work. Do not reset, stash, or overwrite another contributor's changes.
- Use Conventional Commits and explain why.
- End agent-authored commits with `Co-Authored-By: Codex <noreply@openai.com>`.
- A feature-branch history rewrite uses `--force-with-lease`, never bare
  force.
- Merge with a merge commit, never squash. Delete the task branch after
  merge.
- Link a resolved issue with `Closes #<N>`. Partial delivery does not close
  the issue.

## Language and safeguards

Write repository and GitHub artifacts in English. Chat with the owner in
Finnish unless the owner says otherwise.

Prefix resource-heavy local commands with `nice -n 19`: builds, compilation,
test suites, and other CPU-, memory-, or I/O-intensive work. Child processes
inherit the priority. Do not use `taskpolicy -b` on macOS; it confines work
to efficiency cores. Never raise the priority of agent work.

Use the host's sandbox and approval controls. Never read secret files,
expose credentials, or recursively delete broad project paths. Custom-agent
sandbox defaults supplement these rules; they do not replace the current
session permissions.

## Project guide

This repository contains Todo, a web-based todo app that stores tasks in Google Calendar and auto-schedules them into free time slots. Use the documents below for fuller details.

- [DOCTRINE.md](DOCTRINE.md), [VISION.md](VISION.md), and [STACK.md](STACK.md) — the quality doctrine, the product intent, and the stack with its commands and evidence rules. Read them before delivery work. `CLAUDE.md` is the contract for Claude Code.
- [README.md](README.md) — project overview, features, architecture, and local setup instructions.
- [CONTRIBUTING.md](CONTRIBUTING.md) — development workflow, commit expectations, and UI/UX design guidelines.
- [docs/adr/](docs/adr/) — the architecture decisions.

Quick start:

- Install tools and dependencies: `mise trust`, then `mise run setup`
- Create `.env` with the Google OAuth secrets (see `README.md`)
- Develop: `mise run dev`
- Local databases: use only the `mise run` tasks. `dev`, `db:migrate`, and the test tasks start and stop their own PostgreSQL containers: each checkout has its own development database, each test run its own temporary container, and the tasks clean up after ended runs and removed checkouts. Do not start, stop, prune, or delete database containers or volumes with your own `container` or `docker` commands. The tasks use Apple `container` when it is installed (the Mac), else Docker (Linux). They start a stopped Apple `container` service themselves. The `container` CLI fails inside a command sandbox, and the task then names the sandbox as the cause; `.claude/settings.json` runs the database tasks outside it for a plain call such as `mise run verify` (no `cd`, pipe, redirect, or `&&` chain).
- Fast check during development: `mise run light` (no network, container, or database)
- Complete local validation: `mise run verify`; it runs once for each version to merge, and `DOCTRINE.md` Checks states who runs it
- Runtime model: a single web process (`caltodo serve`) handles the API, the action pages, the web app, and the scheduled jobs in-process (no separate worker process)
- Migrations are an explicit start step: `caltodo migrate` runs before `caltodo serve`
- Before committing, run `mise run light` and the tests of the parts that you changed (`STACK.md` §3)
- Keep commits focused: one holistic change per commit; split unrelated or separate fixes into individual commits
