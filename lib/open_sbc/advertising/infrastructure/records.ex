defmodule OpenSbc.Advertising.Infrastructure.AdCampaignRecord do
  @moduledoc false

  use Ecto.Schema
  import Ecto.Changeset

  @timestamps_opts [type: :utc_datetime]

  schema "ad_campaigns" do
    field :target_type, :string
    field :target_id, :integer
    field :active, :boolean, default: true
    field :suspended, :boolean, default: false

    belongs_to :sandbox, OpenSbc.Directory.Infrastructure.SandboxRecord
    belongs_to :advertiser, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end

  def changeset(campaign, attrs) do
    campaign
    |> cast(attrs, [:sandbox_id, :advertiser_id, :target_type, :target_id, :active])
    |> validate_required([:sandbox_id, :advertiser_id, :target_type, :target_id])
    |> unique_constraint([:target_type, :target_id])
  end
end
