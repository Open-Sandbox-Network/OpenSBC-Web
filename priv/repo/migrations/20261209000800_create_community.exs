defmodule OpenSbc.Repo.Migrations.CreateCommunity do
  use Ecto.Migration

  def change do
    create table(:sandbox_comments) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :body, :text, null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:sandbox_comments, [:sandbox_id, :inserted_at])
    create index(:sandbox_comments, [:user_id])

    create table(:sandbox_updates) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :author_id, references(:users, on_delete: :delete_all), null: false
      add :title, :string, null: false
      add :content, :text, null: false
      add :cover_media_id, references(:media, type: :string, on_delete: :nilify_all)
      add :status, :string, null: false, default: "draft"
      add :published_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:sandbox_updates, [:sandbox_id, :status, :published_at])
    create index(:sandbox_updates, [:status, :published_at])
    create index(:sandbox_updates, [:author_id])

    create table(:update_comments) do
      add :update_id, references(:sandbox_updates, on_delete: :delete_all), null: false
      add :author_id, references(:users, on_delete: :delete_all), null: false
      add :content, :text, null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:update_comments, [:update_id, :inserted_at])

    create table(:update_reactions, primary_key: false) do
      add :update_id, references(:sandbox_updates, on_delete: :delete_all), primary_key: true
      add :user_id, references(:users, on_delete: :delete_all), primary_key: true
      add :reaction, :string, primary_key: true

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:update_reactions, [:user_id])

    create table(:sandbox_jobs) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :author_id, references(:users, on_delete: :delete_all), null: false
      add :position_type, :string, null: false
      add :custom_position, :string
      add :title, :string, null: false
      add :description, :text, null: false
      add :requirements, :text, null: false
      add :additional_info, :text
      add :application_method, :text, null: false
      add :compensation_type, :string, null: false, default: "volunteer"
      add :compensation_details, :string
      add :status, :string, null: false, default: "open"
      add :deadline, :date
      add :closed_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:sandbox_jobs, [:sandbox_id, :status, :inserted_at])
    create index(:sandbox_jobs, [:status, :inserted_at])
    create index(:sandbox_jobs, [:author_id])

    create table(:sandbox_suggestions) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :title, :string, null: false
      add :details, :text, null: false
      add :source_url, :string
      add :status, :string, null: false, default: "pending"
      add :reviewed_by_id, references(:users, on_delete: :nilify_all)
      add :reviewed_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:sandbox_suggestions, [:sandbox_id, :status, :inserted_at])
    create index(:sandbox_suggestions, [:status, :inserted_at])

    create table(:suggestion_votes, primary_key: false) do
      add :suggestion_id, references(:sandbox_suggestions, on_delete: :delete_all),
        primary_key: true

      add :user_id, references(:users, on_delete: :delete_all), primary_key: true

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:suggestion_votes, [:user_id])
  end
end
