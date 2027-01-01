defmodule OpenSbc.Repo.Migrations.CreateSupportPortal do
  use Ecto.Migration

  def change do
    create table(:support_tickets) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :subject, :string, null: false
      add :description, :text, null: false
      add :status, :string, null: false, default: "open"
      add :public, :boolean, null: false, default: false
      add :diagnostic_summary, :text

      timestamps(type: :utc_datetime)
    end

    create index(:support_tickets, [:user_id, :updated_at])
    create index(:support_tickets, [:public, :status, :inserted_at])

    create table(:support_replies) do
      add :ticket_id, references(:support_tickets, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :body, :text, null: false
      add :public, :boolean, null: false, default: true

      timestamps(type: :utc_datetime)
    end

    create index(:support_replies, [:ticket_id, :inserted_at])

    create table(:support_diagnostic_consents, primary_key: false) do
      add :user_id, references(:users, on_delete: :delete_all), primary_key: true
      add :enabled, :boolean, null: false, default: true
      add :updated_at, :utc_datetime, null: false
    end

    create table(:support_diagnostic_events) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :path, :string, null: false
      add :status_code, :integer, null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:support_diagnostic_events, [:user_id, :inserted_at])
  end
end
