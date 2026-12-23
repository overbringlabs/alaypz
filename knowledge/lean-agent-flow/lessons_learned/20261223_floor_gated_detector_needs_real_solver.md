---
id: L-20261223-02
date: 2026-12-23
areas: [testing, game-logic]
touches: ["test/**"]
rule: A synthetic "bot-shaped" input stream cannot exercise a piece-floor-gated detector — write the test's bot as a real solver that survives past the floor.
---

# The 40-piece floor makes fake bot streams untestable live

## Symptom

The mid-game ban test fed the game process a perfectly "solver-shaped"
stream (every piece's inputs inside one tick, no soft drops) and the ban
never fired: the game topped out around piece 12–31, far below the
detector's 40-piece floor, and `mid_game_verdict` correctly returned
`:human` for a game too short to judge.

## Cause

Two design facts collided:

1. **The floor is right.** Short games are never accused — a 20-piece
   human game must not be banned because it was fast.
2. **The board is 20×10.** 40 tetrominoes ≈ 160 cells; without line
   clears the stack tops out around piece 26–31 (a greedy 1-ply solver
   with hole-avoidance got 41; naive column sweeps died at 8–19). So a
   game that reaches 40 pieces *necessarily* clears lines — i.e. plays
   like a real solver.

Fake streams therefore die before the gate; only a real solver reaches
it. The first test attempt burned many turns patching solver heuristics
that were fighting the board, not the code under test.

## Rule

When the unit under test is gated on a volume threshold the environment
cannot fake, build the threshold's natural consumer (here: a small
greedy solver in `test/support/`) instead of lowering the threshold or
stubbing the verdict. The solver doubles as documentation of what the
detector is actually defending against.

Supporting gotchas from the same session: board index 0 is the **top**
row (column-height math inverts twice before an orientation probe
settles it); `Enum.min_by/3` with an empty-list fallback hides "no
candidate passed the filters" as `nil` — print stage counts when a plan
comes back empty.