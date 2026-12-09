defmodule OpenSbc.Repo.Migrations.CreateTechnologies do
  use Ecto.Migration

  @categories [
    {"website", 10, "backend", "Backend"},
    {"website", 20, "frontend", "Frontend"},
    {"website", 30, "web-framework", "Web framework"},
    {"website", 40, "ui", "UI"},
    {"website", 50, "database", "Database"},
    {"website", 60, "analytics", "Analytics"},
    {"website", 70, "security", "Security"},
    {"website", 80, "cdn-delivery", "CDN & delivery"},
    {"website", 90, "payments", "Payments"},
    {"website", 100, "authentication", "Authentication"},
    {"website", 110, "libraries-utilities", "Libraries & utilities"},
    {"game", 210, "engine", "Engine"},
    {"game", 220, "client", "Client"},
    {"game", 230, "studio", "Studio"},
    {"game", 240, "launcher", "Launcher"},
    {"game", 250, "game-server", "Game server"},
    {"game", 260, "rendering", "Rendering"},
    {"game", 270, "networking", "Networking"},
    {"game", 280, "player-scripting", "Player scripting"},
    {"game", 290, "asset-pipeline", "Asset pipeline"},
    {"infrastructure", 310, "hosting", "Hosting"},
    {"infrastructure", 320, "tooling", "Tooling"},
    {"infrastructure", 330, "release-platforms", "Release platforms"},
    {"infrastructure", 340, "monitoring", "Monitoring"}
  ]

  def up do
    create table(:technology_categories) do
      add :name, :string, null: false
      add :slug, :string, null: false
      add :position, :integer, null: false, default: 0
      add :group_name, :string, null: false
    end

    create unique_index(:technology_categories, [:slug])
    create unique_index(:technology_categories, [:name])

    flush()

    repo().insert_all(
      "technology_categories",
      for {group, position, slug, name} <- @categories do
        %{group_name: group, position: position, slug: slug, name: name}
      end
    )

    create table(:technologies) do
      add :name, :string, null: false
      add :slug, :string, null: false
      add :icon_media_id, references(:media, type: :string, on_delete: :nilify_all)
      add :created_by_id, references(:users, on_delete: :nilify_all)

      timestamps(type: :utc_datetime)
    end

    create unique_index(:technologies, [:slug])
    create index(:technologies, [:name])

    create table(:technology_category_links, primary_key: false) do
      add :technology_id, references(:technologies, on_delete: :delete_all), primary_key: true

      add :category_id, references(:technology_categories, on_delete: :delete_all),
        primary_key: true
    end

    create index(:technology_category_links, [:category_id])

    create table(:sandbox_technologies) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :technology_id, references(:technologies, on_delete: :delete_all), null: false
      add :category_id, references(:technology_categories, on_delete: :nilify_all)
      add :assigned_by_id, references(:users, on_delete: :nilify_all)

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(
             :sandbox_technologies,
             [:sandbox_id, :technology_id, "coalesce(category_id, 0)"],
             name: :sandbox_technologies_unique_assignment
           )

    create index(:sandbox_technologies, [:technology_id, :sandbox_id])
    create index(:sandbox_technologies, [:category_id, :technology_id])

    create table(:sandbox_category_labels, primary_key: false) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), primary_key: true

      add :category_id, references(:technology_categories, on_delete: :delete_all),
        primary_key: true

      add :label, :string, null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create table(:technology_suggestions) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :technology_id, references(:technologies, on_delete: :delete_all)
      add :proposed_name, :string
      add :proposed_slug, :string
      add :category_id, references(:technology_categories, on_delete: :nilify_all)
      add :note, :string
      add :source_url, :string
      add :status, :string, null: false, default: "pending"
      add :decline_reason, :string
      add :resolved_technology_id, references(:technologies, on_delete: :nilify_all)
      add :reviewed_by_id, references(:users, on_delete: :nilify_all)
      add :reviewed_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:technology_suggestions, [:status, :inserted_at])
    create index(:technology_suggestions, [:sandbox_id, :status, :inserted_at])
    create index(:technology_suggestions, [:user_id, :inserted_at])

    create table(:technology_suggestion_votes, primary_key: false) do
      add :suggestion_id, references(:technology_suggestions, on_delete: :delete_all),
        primary_key: true

      add :user_id, references(:users, on_delete: :delete_all), primary_key: true

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:technology_suggestion_votes, [:user_id])
  end

  def down do
    drop table(:technology_suggestion_votes)
    drop table(:technology_suggestions)
    drop table(:sandbox_category_labels)
    drop table(:sandbox_technologies)
    drop table(:technology_category_links)
    drop table(:technologies)
    drop table(:technology_categories)
  end
end
