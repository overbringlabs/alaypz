defmodule Mix.Tasks.Alaypz.PurgeBots do
  @shortdoc "Delete bot-flagged scores and banned players (operator-gated)."

  @moduledoc """
  Prunes the database of automated play: every `scores` row with
  `bot = true` — plus every row of a banned player, since a condemned
  account's games go together — and every `players` row with
  `banned_at` set is deleted.

  Refuses to run without `--yes` — this is irreversible on production,
  so the operator confirms explicitly:

      mix alaypz.purge_bots --yes
  """
  use Mix.Task

  alias Alaypz.Repo
  alias Alaypz.Players.Player
  alias Alaypz.Scores.Score

  import Ecto.Query

  @impl true
  def run(args) do
    Application.ensure_all_started(:alaypz)

    unless "--yes" in args do
      Mix.raise("""
      purge_bots deletes flagged scores and banned players permanently.
      Re-run with --yes to confirm.
      """)
    end

    {:ok, {scores, players}} =
      Repo.transaction(fn ->
        banned_ids = from(p in Player, where: not is_nil(p.banned_at), select: p.id)

        # A banned player's scores go with them — including rows the
        # per-game detector passed but the account sweep did not flag.
        # Deleting the player first would trip the FK constraint.
        {s, _} =
          Repo.delete_all(
            from(s in Score, where: s.bot == true or s.player_id in subquery(banned_ids))
          )

        {p, _} = Repo.delete_all(from(p in Player, where: not is_nil(p.banned_at)))
        {s, p}
      end)

    require Logger
    Logger.info("purged #{scores} flagged scores and #{players} banned players.")
  end
end
