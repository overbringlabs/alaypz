defmodule Alaypz.AntiCheatTest do
  use ExUnit.Case, async: true

  alias Alaypz.AntiCheat

  # A "solver-shaped" stream: every piece's whole sequence fires inside the
  # gravity tick the previous piece locked on, no soft drops, and the same
  # rotate-twice pattern repeats (the production bot's signature).
  defp bot_inputs(n) do
    # Every piece's whole sequence lands inside one gravity tick — the
    # solver's signature (span 0, same-tick 1.0, no soft drops).
    for i <- 0..(n - 1), reduce: [] do
      acc ->
        tick = i
        acc ++ [[tick, "cw"], [tick, "cw"], [tick, "hard"]]
    end
  end

  # A "human-shaped" stream: inputs spread across ticks, occasional soft
  # drops, no repeated adjacent inputs.
  defp human_inputs(n) do
    for i <- 0..(n - 1), reduce: [] do
      acc ->
        tick = 4 * i
        acc ++ [[tick, "left"], [tick + 1, "left"], [tick + 2, "soft"], [tick + 3, "hard"]]
    end
  end

  # A FAST-but-human profile: inputs spread over ~1.2 ticks (fast player),
  # every piece in one tick, but soft drops pace the descent. The nearest
  # human to the detector's line — production Hasufel measures span 1.18 /
  # same-tick 0.25 / soft 0.48; this must stay human.
  defp fast_human_inputs(n) do
    for i <- 0..(n - 1), reduce: [] do
      acc ->
        t = 6 * i
        acc ++ [[t, "left"], [t + 1, "left"], [t + 2, "soft"], [t + 3, "soft"], [t + 4, "hard"]]
    end
  end

  test "a fast human is never accused" do
    replay = %{"seed" => 1, "ticks" => 400, "inputs" => fast_human_inputs(60)}
    assert {:human, m} = AntiCheat.verdict(replay)
    assert m.pieces == 60
    assert m.span_mean > 0
    assert m.soft_share > 0
  end

  test "flags a solver-shaped stream" do
    replay = %{"seed" => 1, "ticks" => 200, "inputs" => bot_inputs(60)}
    assert {:bot, m} = AntiCheat.verdict(replay)
    assert m.pieces == 60
    assert m.span_mean == 0.0
    assert m.same_tick_share == 1.0
  end

  test "clears a human-shaped stream" do
    replay = %{"seed" => 1, "ticks" => 300, "inputs" => human_inputs(60)}
    assert {:human, m} = AntiCheat.verdict(replay)
    assert m.pieces == 60
    assert m.span_mean == 3.0
    assert m.soft_share > 0
  end

  test "a short game is never accused, however fast" do
    replay = %{"seed" => 1, "ticks" => 10, "inputs" => bot_inputs(10)}
    assert {:human, m} = AntiCheat.verdict(replay)
    assert m.pieces == 10
  end

  test "nil and malformed replays are human" do
    assert {:human, _} = AntiCheat.verdict(nil)
    assert {:human, _} = AntiCheat.verdict(%{})
    assert {:human, _} = AntiCheat.verdict(%{"inputs" => []})
    assert {:human, _} = AntiCheat.verdict(%{"inputs" => ["junk"]})
  end

  test "mid-game verdict accepts the live atom-action log" do
    inputs =
      for i <- 0..59, reduce: [] do
        acc -> acc ++ [{i, :cw}, {i, :cw}, {i, :hard}]
      end

    assert {:bot, m} = AntiCheat.mid_game_verdict(%{seed: 1, ticks: 200, inputs: inputs})
    assert m.pieces == 60
  end

  test "metrics on an empty stream are zeroed, not crashed" do
    assert %{pieces: 0} = AntiCheat.metrics(%{"inputs" => []})
  end
end
