---
id: L-20261223-01
date: 2026-12-23
areas: [testing, ecto, sqlite]
touches: ["test/**", "lib/**"]
rule: Run probes under `mix test`'s sandbox or clean the test db after — `mix run` writes straight to `alaypz_test.db` and leaks rows into later test runs.
---

# `mix run` is not sandboxed — probe writes leak into the test db

## Symptom

After a session of debugging probes (`mix run /tmp/probe.exs` against
`MIX_ENV=test`), `mix test` started failing with scores that belonged to
none of the test's rows: a leaderboard test saw `672` where it expected
`120`, and a player page rendered rows from earlier probe runs.

## Cause

`Alaypz.DataCase` wraps `mix test` in the Ecto sandbox (rollback per
test). `mix run` does **not** start the sandbox owner — every
`Scores.record/1` in a probe committed straight to `priv/../alaypz_test.db`
(the repo's test database), and those rows outlived the probe. The next
`mix test` saw them as pre-existing data.

Two aggravators worth remembering:

- The failure looked like *my code* broke ranking — it was contamination.
  A baseline check (`git stash`) is blocked in a shared checkout, so the
  fast diagnostic is "where do these magic numbers come from": query the
  db file directly (`sqlite3`/python) and match the value to a probe.
- The test db path is `Path.expand("../alaypz_test.db", __DIR__)` from
  `config/test.exs` — i.e. the **repo root**, not `priv/`. Probing
  `priv/alaypz_test.db` shows an empty file and proves nothing.

## Rule

Prefer driving probes through `mix test` (sandboxed, rolled back). When a
standalone `mix run` probe is unavoidable, delete its rows before
finishing — or at minimum before the next suite run — and remember the db
lives at the repo root.