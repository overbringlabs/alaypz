defmodule AlaypzWeb.ShameLiveTest do
  use AlaypzWeb.ConnCase

  require Phoenix.ConnTest
  import Phoenix.LiveViewTest

  alias Alaypz.Players
  alias Alaypz.Scores

  defp solver_inputs do
    for t <- 0..59, reduce: [] do
      acc -> acc ++ [[t, "cw"], [t, "cw"], [t, "hard"]]
    end
  end

  defp human_inputs do
    for i <- 0..59, reduce: [] do
      acc ->
        acc ++ [[4 * i, "left"], [4 * i + 1, "left"], [4 * i + 2, "soft"], [4 * i + 3, "hard"]]
    end
  end

  defp record(player, inputs, score) do
    Scores.record(%{
      player_id: player.id,
      score: score,
      lines: 10,
      level: 1,
      end_reason: "finished",
      board: String.duplicate(".", 200),
      seed: 1,
      replay: %{"seed" => 1, "ticks" => 300, "inputs" => inputs}
    })
  end

  test "the empty state shows while nothing is condemned", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/shame")
    assert has_element?(view, "#shame-empty", "Clean so far")
  end

  test "visiting the page judges games: condemned rows land on the wall, off the leaderboard",
       %{conn: conn} do
    {:ok, bot, _} = Players.claim_name("shame-bot")
    {:ok, human, _} = Players.claim_name("shame-human")

    {:ok, condemned} = record(bot, solver_inputs(), 5000)
    {:ok, clean} = record(human, human_inputs(), 4000)

    {:ok, view, _html} = live(conn, "/shame")

    assert has_element?(view, "#shame-#{condemned.id}")
    refute has_element?(view, "#shame-#{clean.id}")

    # The leaderboard never shows the condemned row.
    {:ok, lb, _} = live(conn, "/leaderboard")
    refute has_element?(lb, "#lb-#{condemned.id}")
    assert has_element?(lb, "#lb-#{clean.id}")
  end

  test "a condemned player's page shows only their clean games", %{conn: conn} do
    {:ok, bot, _} = Players.claim_name("shame-bot2")

    {:ok, condemned} = record(bot, solver_inputs(), 5000)

    # Judge the condemned run first: flagging the account also taints
    # every unflagged game, so the clean run must be recorded after.
    Scores.flag_bots(bot)

    {:ok, clean} = record(bot, human_inputs(), 300)

    {:ok, view, _html} = live(conn, "/u/shame-bot2")
    # The condemned run is judged and pruned on view; only the clean one stays.
    assert has_element?(view, "#ps-board-#{clean.id}")
    refute has_element?(view, "#ps-board-#{condemned.id}")
  end
end
