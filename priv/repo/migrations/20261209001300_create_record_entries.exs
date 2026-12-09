defmodule OpenSbc.Repo.Migrations.CreateRecordEntries do
  use Ecto.Migration

  def change do
    create table(:record_entries) do
      add :sandbox_id, references(:sandboxes, on_delete: :nilify_all)
      add :chain_sandbox_id, :integer, null: false
      add :sandbox_slug, :string, null: false
      add :sandbox_name, :string, null: false
      add :sequence, :integer, null: false
      add :kind, :string, null: false
      add :title, :string, null: false
      add :body, :text
      add :occurred_on, :date
      add :corrects_sequence, :integer
      add :signers, :text, null: false
      add :recorded_at, :utc_datetime, null: false
      add :previous_hash, :string
      add :hash, :string, null: false
      add :signature, :string, null: false
      add :key_id, :string, null: false
    end

    create unique_index(:record_entries, [:chain_sandbox_id, :sequence])
    create unique_index(:record_entries, [:hash])
    create index(:record_entries, [:recorded_at])
    create index(:record_entries, [:kind, :recorded_at])
  end
end
