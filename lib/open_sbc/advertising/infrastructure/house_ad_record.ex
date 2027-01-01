defmodule OpenSbc.Advertising.Infrastructure.HouseAdRecord do
  @moduledoc false

  use Ecto.Schema

  schema "house_ads" do
    field :surface, :string
    field :title, :string
    field :path, :string
    field :position, :integer
    field :active, :boolean, default: true
  end
end
