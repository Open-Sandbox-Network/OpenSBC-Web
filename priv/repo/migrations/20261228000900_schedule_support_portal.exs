defmodule OpenSbc.Repo.Migrations.ScheduleSupportPortal do
  use Ecto.Migration

  def change do
    execute(
      """
      INSERT INTO feature_flags (key, enabled, starts_at)
      VALUES ('support_portal', 1, '2027-01-01T00:00:00Z')
      """,
      "DELETE FROM feature_flags WHERE key = 'support_portal'"
    )
  end
end
