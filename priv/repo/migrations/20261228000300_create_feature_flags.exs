defmodule OpenSbc.Repo.Migrations.CreateFeatureFlags do
  use Ecto.Migration

  def change do
    create table(:feature_flags, primary_key: false) do
      add(:key, :string, primary_key: true)
      add(:enabled, :boolean, null: false, default: true)
      add(:starts_at, :utc_datetime)
      add(:ends_at, :utc_datetime)
      add(:trial_until, :utc_datetime)
      add(:required_at, :utc_datetime)
    end

    execute(
      """
      INSERT INTO feature_flags (key, enabled, starts_at, required_at)
      VALUES ('ats_applications', 1, '2027-01-01T00:00:00Z', '2027-01-22T00:00:00Z')
      """,
      "DELETE FROM feature_flags WHERE key = 'ats_applications'"
    )

    execute(
      """
      INSERT INTO feature_flags (key, enabled, starts_at, trial_until)
      VALUES
        ('advertising_sandboxes', 1, '2027-01-01T00:00:00Z', '2027-01-22T00:00:00Z'),
        ('advertising_jobs', 1, '2027-01-08T00:00:00Z', '2027-01-22T00:00:00Z'),
        ('advertising_updates', 1, '2027-01-15T00:00:00Z', '2027-01-22T00:00:00Z')
      """,
      """
      DELETE FROM feature_flags
      WHERE key IN ('advertising_sandboxes', 'advertising_jobs', 'advertising_updates')
      """
    )
  end
end
