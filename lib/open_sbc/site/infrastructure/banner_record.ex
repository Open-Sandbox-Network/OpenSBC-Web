defmodule OpenSbc.Site.Infrastructure.BannerRecord do
  @moduledoc false

  use Ecto.Schema

  @timestamps_opts [type: :utc_datetime]

  schema "site_banners" do
    field :message, :string
    field :level, :string, default: "info"
    field :link_url, :string
    field :link_label, :string
    field :active, :boolean, default: false

    belongs_to :created_by, OpenSbc.Accounts.Infrastructure.UserRecord

    timestamps()
  end
end
