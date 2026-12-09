defmodule OpenSbc.Repo.Migrations.AddSandboxShutdowns do
  use Ecto.Migration

  def change do
    alter table(:sandboxes) do
      add :shut_down_on, :date
      add :shutdown_record_id, :integer
    end

    create index(:sandboxes, [:shut_down_on])

    create table(:record_snapshots, primary_key: false) do
      add :record_entry_id, references(:record_entries, on_delete: :delete_all), primary_key: true

      add :data, :text, null: false
    end
  end
end
