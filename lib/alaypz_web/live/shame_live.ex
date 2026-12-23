defmodule AlaypzWeb.ShameLive do
  @moduledoc """
  `/shame`: the wall of shame — every game condemned by the detector
  (newest first), grouped by player, with each condemned player's flag
  count and best condemned score. Static; the detector runs when the
  page loads so newly condemned games show up immediately.
  """
  use AlaypzWeb, :live_view

  alias Alaypz.Players
  alias Alaypz.Scores

  @impl true
  def mount(_params, _session, socket) do
    # Judge every game not yet judged, then read the wall.
    for player <- Players.list(), do: Scores.flag_bots(player)

    rows =
      Scores.list_flagged()
      |> Enum.map(&Map.put(&1, :player_name, &1.player && &1.player.name))

    {:ok, assign(socket, rows: rows)}
  end
end
