# LESSONS_LEARNED — generated index of re-diagnosis preventers

Built from the front-matter of each body in `lessons_learned/`, beside this index. Do not
hand-edit a row: amend the body and regenerate. One lesson per body: symptom, cause, rule next
time. **The row is the rule, not the story** — the body carries the evidence.

## Entries

| **Title** (YYYY-MM-DD) | areas | Rule: the guard, in one sentence. | `lessons_learned/YYYYMMDD_slug.md` |
|---|---|---|---|
| **DynamicSupervisor restart default** (2026-11-06) | elixir, otp, supervision, testing | A `DynamicSupervisor.start_child` map without an explicit `restart:` defaults to `restart: :permanent` — which restarts the child on *every* termination, including explicit `GenServer.stop`. Set `restart: :temporary` for explicitly-started, explicitly-stopped workers, or stopped "ghosts" re-take their resources and rapid stop/start cycles trip the supervisor's restart intensity, shutting the whole supervisor (and every sibling) down. | `lessons_learned/20261106_dynamicsupervisor_restart_default.md` |
| **LV 1.2 `handleEvent` is a subscription** (2026-11-06) | liveview, javascript, hooks | In LiveView 1.2 a hook's `handleEvent` is a *subscription* API — `this.handleEvent(name, payload => ...)` listens for the server-pushed `phx:<name>` window event; overriding it as a method named `handleEvent(event, payload)` receives nothing, because the client routes every server `push_event` through `liveSocket.dispatchEvent`, which is `window.dispatchEvent(new CustomEvent("phx:" + event, { detail: payload }))`. | `lessons_learned/20261106_lv12_handleevent_subscription.md` |
| **OTP/Ecto API drift** (2026-11-06) | elixir, otp, ecto, testing | Before calling an OTP or Ecto API, verify it exists in the installed version (deps/ source + function_exported?) — OTP 29 and Ecto 3.14 removed/renamed several long-standing APIs. | `lessons_learned/20261106_otp29_ecto314_api_drift.md` |
| **Floor-gated detector needs a real solver** (2026-12-23) | testing, game-logic | A synthetic "bot-shaped" input stream cannot exercise a piece-floor-gated detector — write the test's bot as a real solver that survives past the floor. | `lessons_learned/20261223_floor_gated_detector_needs_real_solver.md` |
| **`mix run` is not sandboxed** (2026-12-23) | testing, ecto, sqlite | Run probes under `mix test`'s sandbox or clean the test db after — `mix run` writes straight to `alaypz_test.db` and leaks rows into later test runs. | `lessons_learned/20261223_mix_run_test_db_contamination.md` |

## Row shape

| **Title** (YYYY-MM-DD) | areas | Rule: the guard, in one sentence. | `lessons_learned/YYYYMMDD_slug.md` |

## Body front-matter

```yaml
---
id: L-YYYYMMDD-NN
date: YYYY-MM-DD
areas: [liveview, testing]
touches: ["lib/**", "test/**"]
rule: The guard, in one sentence, in the imperative.
---
```
