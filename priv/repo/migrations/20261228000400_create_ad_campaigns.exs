defmodule OpenSbc.Repo.Migrations.CreateAdCampaigns do
  use Ecto.Migration

  def change do
    create table(:ad_campaigns) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :target_type, :string, null: false
      add :target_id, :integer, null: false
      add :active, :boolean, null: false, default: true

      timestamps(type: :utc_datetime)
    end

    create unique_index(:ad_campaigns, [:target_type, :target_id])
    create index(:ad_campaigns, [:target_type, :active, :inserted_at])
    create index(:ad_campaigns, [:sandbox_id, :active])
  end
end
