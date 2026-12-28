defmodule OpenSbc.Repo.Migrations.CreateHouseAds do
  use Ecto.Migration

  def change do
    create table(:house_ads) do
      add(:surface, :string, null: false)
      add(:title, :string, null: false)
      add(:path, :string, null: false)
      add(:position, :integer, null: false)
      add(:active, :boolean, null: false, default: true)
    end

    create(index(:house_ads, [:surface, :active, :position]))

    execute(
      """
      INSERT INTO feature_flags (key, enabled, starts_at, ends_at)
      VALUES ('house_feature_ads', 1, '2027-01-01T00:00:00Z', '2027-01-27T00:00:00Z')
      """,
      "DELETE FROM feature_flags WHERE key = 'house_feature_ads'"
    )

    execute(
      """
      INSERT INTO house_ads (surface, title, path, position, active)
      VALUES
        ('home', 'Discover built-in job applications', '/jobs', 1, 1),
        ('home', 'Explore sponsored promotions', '/manage', 2, 1),
        ('home', 'Get to know the support portal', '/support', 3, 1),
        ('jobs', 'Find a role and apply online', '/jobs#open-roles', 1, 1)
      """,
      "DELETE FROM house_ads"
    )
  end
end
