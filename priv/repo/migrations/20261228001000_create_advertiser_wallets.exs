defmodule OpenSbc.Repo.Migrations.CreateAdvertiserWallets do
  use Ecto.Migration

  def change do
    execute(
      """
      INSERT INTO feature_flags (key, enabled)
      VALUES ('advertising_billing', 0)
      """,
      "DELETE FROM feature_flags WHERE key = 'advertising_billing'"
    )

    create table(:advertiser_wallets) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :balance_microunits, :integer, null: false, default: 0
      add :total_spent_microunits, :integer, null: false, default: 0
      add :milestone_credit_granted, :boolean, null: false, default: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:advertiser_wallets, [:user_id])

    create table(:advertising_billing_events) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :campaign_id, references(:ad_campaigns, on_delete: :delete_all)
      add :kind, :string, null: false
      add :amount_microunits, :integer, null: false
      add :stripe_session_id, :string
      add :visitor_hash, :string
      add :event_day, :date

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:advertising_billing_events, [:stripe_session_id])

    create unique_index(:advertising_billing_events, [
             :campaign_id,
             :kind,
             :visitor_hash,
             :event_day
           ])

    create index(:advertising_billing_events, [:user_id, :kind])

    create index(
             :advertising_billing_events,
             [:event_day],
             where: "visitor_hash IS NOT NULL"
           )
  end
end
