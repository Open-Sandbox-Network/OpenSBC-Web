defmodule OpenSbc.Repo.Migrations.CreateDirectory do
  use Ecto.Migration

  def change do
    create table(:sandboxes) do
      add :name, :string, null: false, collation: "nocase"
      add :slug, :string, null: false
      add :description, :text
      add :tags, :string
      add :website_url, :string
      add :website_status, :string, null: false, default: "Unknown"
      add :client_status, :string, null: false, default: "Unknown"
      add :dimension, :string, null: false, default: "3D"
      add :access_stage, :string, null: false, default: "Open"
      add :notice, :string, null: false, default: "none"
      add :community_notice, :text
      add :discord_invite, :string
      add :community_url, :string
      add :icon_media_id, references(:media, type: :string, on_delete: :nilify_all)
      add :banner_media_id, references(:media, type: :string, on_delete: :nilify_all)
      add :published, :boolean, null: false, default: true
      add :locked, :boolean, null: false, default: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:sandboxes, [:slug])
    create index(:sandboxes, [:name])
    create index(:sandboxes, [:published, :notice])

    create table(:sandbox_owners, primary_key: false) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), primary_key: true
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :assigned_by_id, references(:users, on_delete: :nilify_all)
      add :assigned_at, :utc_datetime, null: false
      add :active, :boolean, null: false, default: true
      add :publishing_suspended, :boolean, null: false, default: false
    end

    create index(:sandbox_owners, [:user_id, :active])

    create table(:owner_activity) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :action, :string, null: false
      add :target_type, :string, null: false
      add :target_id, :integer
      add :details, :text

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:owner_activity, [:sandbox_id, :inserted_at])
    create index(:owner_activity, [:user_id, :inserted_at])

    create table(:sandbox_screenshots) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :media_id, references(:media, type: :string, on_delete: :delete_all), null: false
      add :caption, :string
      add :position, :integer, null: false, default: 0
      add :created_by_id, references(:users, on_delete: :nilify_all)

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:sandbox_screenshots, [:sandbox_id, :position, :id])

    create table(:sandbox_source_links) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :url, :string, null: false, collation: "nocase"
      add :host, :string, null: false
      add :forge, :string, null: false
      add :handle, :string, null: false
      add :repo, :string
      add :label, :string
      add :added_by_id, references(:users, on_delete: :nilify_all)

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:sandbox_source_links, [:sandbox_id, :url])

    create table(:sandbox_claims) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :message, :text, null: false
      add :status, :string, null: false, default: "pending"
      add :reviewed_by_id, references(:users, on_delete: :nilify_all)
      add :reviewed_at, :utc_datetime

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:sandbox_claims, [:status, :inserted_at])
    create index(:sandbox_claims, [:user_id, :status])

    create unique_index(:sandbox_claims, [:sandbox_id, :user_id],
             where: "status = 'pending'",
             name: :sandbox_claims_one_pending_per_user
           )

    create table(:sandbox_edit_history) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :nilify_all)
      add :fields, :string, null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:sandbox_edit_history, [:sandbox_id, :inserted_at])
  end
end
