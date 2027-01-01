defmodule OpenSbc.Repo.Migrations.AddRolloutAdminControls do
  use Ecto.Migration

  def change do
    alter table(:site_notices) do
      add :enabled, :boolean, null: false, default: true
    end

    alter table(:ad_campaigns) do
      add :suspended, :boolean, null: false, default: false
    end
  end
end
