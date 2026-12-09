defmodule OpenSbc.Repo.Migrations.CreateSiteMonitoring do
  use Ecto.Migration

  def change do
    create table(:site_monitors, primary_key: false) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), primary_key: true
      add :url, :string, null: false
      add :state, :string, null: false, default: "unknown"
      add :consecutive_failures, :integer, null: false, default: 0
      add :pending_failure_at, :utc_datetime
      add :down_since, :utc_datetime
      add :changed_at, :utc_datetime
      add :last_checked_at, :utc_datetime
      add :alerts_enabled, :boolean, null: false, default: true
    end

    create table(:site_checks) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :checked_at, :utc_datetime, null: false
      add :outcome, :string, null: false
      add :status, :integer
      add :failure, :string
      add :response_ms, :integer
    end

    create index(:site_checks, [:sandbox_id, :checked_at])
    create index(:site_checks, [:checked_at])

    create table(:site_check_days, primary_key: false) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), primary_key: true
      add :day, :date, primary_key: true
      add :checks, :integer, null: false, default: 0
      add :up_checks, :integer, null: false, default: 0
    end

    create table(:site_outages) do
      add :sandbox_id, references(:sandboxes, on_delete: :delete_all), null: false
      add :started_at, :utc_datetime, null: false
      add :ended_at, :utc_datetime
    end

    create index(:site_outages, [:sandbox_id, :started_at])
  end
end
