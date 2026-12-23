defmodule Alaypz.Repo.Migrations.AddBotFlags do
  use Ecto.Migration

  def change do
    alter table(:scores) do
      add :bot, :boolean, default: false, null: false
    end

    alter table(:players) do
      add :banned_at, :naive_datetime
    end

    create index(:scores, [:bot])
  end
end
