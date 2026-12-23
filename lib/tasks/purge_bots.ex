defmodule Mix.Tasks.Alaypz.PurgeBots do
  @shortdoc "Delete bot-flagged scores and banned players (operator-gated)."

  @moduledoc """
  Prunes the database of automated play: every `scores` row with
  `bot = true` and every `players` row with `banned_at` set is deleted.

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

    {scores, players} =
      Repo.transaction(fn ->
        {s, _} = Repo.delete_all(from(s in Score, where: s.bot == true))
        {p, _} = Repo.delete_all(from(p in Player, where: not is_nil(p.banned_at)))
        {s, p}
      end)

    Mix.shell().info("purged #{scores} flagged scores and #{players} banned players.")
  end
end
