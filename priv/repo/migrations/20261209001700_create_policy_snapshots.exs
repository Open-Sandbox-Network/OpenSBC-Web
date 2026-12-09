defmodule OpenSbc.Repo.Migrations.CreatePolicySnapshots do
  use Ecto.Migration

  def change do
    create table(:policy_sources) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :kind, :string, null: false
      add :url, :string, size: 2048
      add :manual, :boolean, null: false, default: false
      add :status, :string, null: false, default: "pending"
      add :last_checked_at, :utc_datetime
      add :last_changed_at, :utc_datetime
    end

    create unique_index(:policy_sources, [:sandbox_id, :kind])

    create table(:policy_versions) do
      add :source_id, references(:policy_sources, on_delete: :delete_all), null: false
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :kind, :string, null: false
      add :url, :string, size: 2048, null: false
      add :text, :text, null: false
      add :digest, :string, null: false
      add :captured_at, :utc_datetime, null: false
    end

    create index(:policy_versions, [:source_id, :captured_at])
  end
end
