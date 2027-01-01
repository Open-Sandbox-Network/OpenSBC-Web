defmodule OpenSbc.Repo.Migrations.AddAtsOptInAndTimedNotice do
  use Ecto.Migration

  def up do
    alter table(:sandbox_jobs) do
      add :ats_enabled, :boolean, null: false, default: false
    end

    create table(:site_notices, primary_key: false) do
      add :notice_key, :string, primary_key: true
      add :visible_from, :utc_datetime, null: false
      add :visible_until, :utc_datetime, null: false
    end

    execute """
    INSERT INTO site_notices (notice_key, visible_from, visible_until)
    VALUES ('new-ats', '2026-12-30T00:00:00Z', '2027-01-20T00:00:00Z')
    """
  end

  def down do
    drop table(:site_notices)

    alter table(:sandbox_jobs) do
      remove :ats_enabled
    end
  end
end
