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
    {:ok, _view, html} = live(conn, "/shame")
    assert html =~ "shame-empty"
    assert html =~ "Clean so far"
  end

  test "visiting the page judges games: condemned rows land on the wall, off the leaderboard",
       %{conn: conn} do
    {:ok, bot, _} = Players.claim_name("shame-bot")
    {:ok, human, _} = Players.claim_name("shame-human")

    {:ok, condemned} = record(bot, solver_inputs(), 5000)
    {:ok, clean} = record(human, human_inputs(), 4000)

    {:ok, _view, html} = live(conn, "/shame")

    assert html =~ "shame-#{condemned.id}"
    assert html =~ "shame-bot"
    refute html =~ "shame-#{clean.id}"

    # The leaderboard never shows the condemned row.
    {:ok, _view, lb_html} = live(conn, "/leaderboard")
    refute lb_html =~ "lb-#{condemned.id}"
    assert lb_html =~ "lb-#{clean.id}"
  end

  test "a condemned player's page shows only their clean games", %{conn: conn} do
    {:ok, bot, _} = Players.claim_name("shame-bot2")

    {:ok, _} = record(bot, solver_inputs(), 5000)

    {:ok, _} = record(bot, human_inputs(), 300)

    {:ok, _view, html} = live(conn, "/u/shame-bot2")
    # The condemned run is judged and pruned on view; only the clean one stays.
    ids = Regex.scan(~r/ps-board-(\d+)/, html) |> Enum.map(&Enum.at(&1, 1)) |> MapSet.new()
    assert MapSet.size(ids) == 1
    assert html =~ "300"
  end
end
