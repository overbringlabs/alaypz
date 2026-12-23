defmodule Alaypz.PurgeBotsTest do
  use Alaypz.DataCase
  @moduletag :repo_sandbox

  alias Alaypz.Players
  alias Alaypz.Scores

  defp board_string() do
    String.duplicate(".", 200)
  end

  defp record(player, score) do
    assert {:ok, s} =
             Scores.record(%{
               player_id: player.id,
               score: score,
               lines: 10,
               level: 1,
               end_reason: "finished",
               board: board_string()
             })

    s
  end

  test "purge deletes flagged scores and banned players together, FK-safe" do
    {:ok, bot, _} = Players.claim_name("Purge-Bot-Run")
    {:ok, human, _} = Players.claim_name("Purge-Human-Run")

    flagged = record(bot, 900)
    unflagged = record(bot, 500)
    clean = record(human, 400)

    # The shape a live ban_game leaves behind: banned_at stamped, but
    # only the current game flagged — the player's other rows survive
    # the per-game flag and would orphan on player delete.
    now = NaiveDateTime.utc_now() |> NaiveDateTime.truncate(:second)

    Alaypz.Repo.update!(Ecto.Changeset.change(bot, banned_at: now))

    Alaypz.Repo.update!(Ecto.Changeset.change(flagged, bot: true))

    Mix.Tasks.Alaypz.PurgeBots.run(["--yes"])

    # Flagged AND unflagged rows of the banned player are gone; the
    # clean player and their game survive; no FK violation (the whole
    # point of sweeping the player's scores in the same transaction).
    refute Alaypz.Repo.get(Alaypz.Scores.Score, flagged.id)
    refute Alaypz.Repo.get(Alaypz.Scores.Score, unflagged.id)
    assert Alaypz.Repo.get(Alaypz.Scores.Score, clean.id)
    refute Alaypz.Repo.get(Alaypz.Players.Player, bot.id)
    assert Alaypz.Repo.get(Alaypz.Players.Player, human.id)
  end

  test "purge refuses without --yes" do
    assert_raise Mix.Error, fn -> Mix.Tasks.Alaypz.PurgeBots.run([]) end
  end
end
