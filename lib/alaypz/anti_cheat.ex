defmodule Alaypz.AntiCheat do
  @moduledoc """
  Pure bot-detection over a game's recorded input stream.

  Two clocks drive the game: the gravity tick (level-dependent, floor
  100 ms) and the player's key events. A solver driven by the
  deterministic 7-bag reads the queue, computes the landing, and fires
  the whole move sequence within a tick or two — level 1 gives 500 ms,
  and no human places a piece that fast.

  The signal is therefore threefold, each leg independently measurable
  from `{"seed", "ticks", "inputs"}` alone (the persisted replay shape):

  1. **Window span** — a piece's inputs run from its first input to its
     lock. A solver reads the queue, computes the landing and fires the
     whole sequence inside one or two gravity ticks (`span_mean` ≤ 1).
     Humans space their keys across ticks: every recorded human game
     measures 1.7–7.0 (Petros, a slow player, 17).
  2. **Same-tick windows** — the share of pieces whose *entire* sequence
     landed on a single tick (`same_tick_share`). Level 1 gives 500 ms
     per tick; 50%+ of pieces finished inside one tick is not human.
     Humans measure ≤ 0.25.
  3. **Zero soft-drop** — the engine's soft-drop input exists for humans
     to pace descent; a solver never needs it (`soft_share`).

  `verdict/1` weighs all three with a floor on pieces analysed, so short
  games (and thus short human sessions) are never accused. Thresholds
  were calibrated against the production database (2026-12-23): across
  all 40+ piece games, only the flagged bot's player trips any leg.

  This module is pure data-in, verdict-out: no Repo, no process, no IO.
  The live hook (`Alaypz.Games.Game`) calls `mid_game_verdict/1` on the
  running input log; the after-the-fact path (pruning, wall of shame)
  calls `verdict/1` on the persisted replay.
  """

  @min_pieces 40
  @span_mean 1.0
  @same_tick_share 0.5
  @soft_share 0.05

  @doc """
  Verdict for a recorded game: `{:human, metrics}` or
  `{:bot, metrics}`. A game too short to judge is `:human` (the floor is
  the guard, not the thresholds).
  """
  @spec verdict(map() | nil) :: {:human | :bot, map()}
  def verdict(nil), do: {:human, %{pieces: 0}}

  def verdict(%{"inputs" => inputs} = replay) when is_list(inputs) do
    metrics = metrics(replay)

    flagged =
      metrics.pieces >= @min_pieces and
        (metrics.span_mean <= @span_mean or metrics.same_tick_share >= @same_tick_share) and
        metrics.soft_share <= @soft_share

    {if(flagged, do: :bot, else: :human), metrics}
  end

  def verdict(_), do: {:human, %{pieces: 0}}

  @doc """
  Mid-game verdict over a running game's recorded state
  (`%{seed, ticks, inputs}` with atom actions, as `Alaypz.Games.Game`
  keeps it). Same rules and floor as `verdict/1`; the live hook only
  asks once the game is long enough to judge.
  """
  @spec mid_game_verdict(map()) :: {:human | :bot, map()}
  def mid_game_verdict(%{inputs: inputs} = state) when is_list(inputs) do
    replay = %{
      "seed" => state[:seed],
      "ticks" => state[:ticks],
      "inputs" => Enum.map(inputs, fn {tick, action} -> [tick, to_string(action)] end)
    }

    verdict(replay)
  end

  @doc "The per-game metrics, computed from the replay in one pass."
  @spec metrics(map() | nil) :: map()
  def metrics(nil), do: %{pieces: 0}

  def metrics(%{"inputs" => inputs}) when is_list(inputs) do
    # A piece window: every input up to and including its lock ("hard"),
    # as `{start_tick, end_tick}`.
    {wins, _start} =
      Enum.reduce(inputs, {[], nil}, fn
        [tick, "hard"], {wins, start} -> {[{start || tick, tick} | wins], nil}
        [tick, _action], {wins, start} -> {wins, start || tick}
        _malformed, acc -> acc
      end)

    windows = Enum.reverse(wins)

    pieces = length(windows)

    if pieces == 0 do
      %{pieces: 0}
    else
      # Span: ticks between a piece's first input and its lock.
      spans = Enum.map(windows, fn {s, e} -> e - s end)

      same_tick = Enum.count(spans, &(&1 == 0))

      total = length(inputs)
      soft = Enum.count(inputs, &match?([_tick, "soft"], &1))

      %{
        pieces: pieces,
        inputs: total,
        span_mean: Enum.sum(spans) / pieces,
        same_tick_share: same_tick / pieces,
        soft_share: if(total > 0, do: soft / total, else: 0.0)
      }
    end
  end
end
