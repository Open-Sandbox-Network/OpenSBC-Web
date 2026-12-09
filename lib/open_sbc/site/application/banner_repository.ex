defmodule OpenSbc.Site.Application.BannerRepository do
  @moduledoc false

  alias OpenSbc.Site.Domain.Banner

  @callback active() :: Banner.t() | nil

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
