defmodule OpenSbc.Repo.Migrations.AssignAdvertisersToCampaigns do
  use Ecto.Migration

  def change do
    alter table(:ad_campaigns) do
      add :advertiser_id, references(:users, on_delete: :nilify_all)
    end

    execute(
      """
      UPDATE ad_campaigns
      SET advertiser_id = (
        SELECT user_id
        FROM sandbox_owners
        WHERE sandbox_id = ad_campaigns.sandbox_id AND active = 1
        LIMIT 1
      )
      """,
      "UPDATE ad_campaigns SET advertiser_id = NULL"
    )

    create index(:ad_campaigns, [:advertiser_id])
  end
end
