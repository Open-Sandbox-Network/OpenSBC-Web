defmodule OpenSbc.Repo.Migrations.CreateRecordDraftsAndSuggestions do
  use Ecto.Migration

  def change do
    create table(:record_drafts, primary_key: false) do
      add :token_digest, :string, primary_key: true
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :action, :string, null: false
      add :content, :text, null: false
      add :expires_at, :utc_datetime, null: false
    end

    create index(:record_drafts, [:expires_at])

    create table(:record_suggestions) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :title, :string, null: false
      add :body, :text
      add :occurred_on, :date
      add :status, :string, null: false, default: "pending"
      add :reviewed_by_id, references(:users, on_delete: :nilify_all)
      add :reviewed_at, :utc_datetime

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:record_suggestions, [:status, :inserted_at])
    create index(:record_suggestions, [:sandbox_id, :user_id, :status])
  end
end
