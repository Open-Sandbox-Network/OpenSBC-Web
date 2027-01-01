defmodule OpenSbc.Advertising.Infrastructure.AdvertiserWalletRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime]

  schema "advertiser_wallets" do
    field :balance_microunits, :integer, default: 0
    field :total_spent_microunits, :integer, default: 0
    field :milestone_credit_granted, :boolean, default: false

    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end

defmodule OpenSbc.Advertising.Infrastructure.AdvertisingBillingEventRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "advertising_billing_events" do
    field :kind, :string
    field :amount_microunits, :integer
    field :stripe_session_id, :string
    field :visitor_hash, :string
    field :event_day, :date

    belongs_to :user, OpenSbc.Accounts.Infrastructure.UserRecord
    belongs_to :campaign, OpenSbc.Advertising.Infrastructure.AdCampaignRecord

    timestamps()
  end
end
