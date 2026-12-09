defmodule OpenSbc.Repo.Migrations.AddSiteMonitorAlerts do
  use Ecto.Migration

  def change do
    alter table(:site_monitors) do
      add :alerts_sent, :integer, null: false, default: 0
      add :last_alert_at, :utc_datetime
      add :acknowledged_at, :utc_datetime
    end
  end
end
