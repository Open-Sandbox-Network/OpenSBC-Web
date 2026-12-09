defmodule OpenSbc.Site.Application.ShowActiveBanner do
  @moduledoc false

  alias OpenSbc.Site.Application.BannerRepository

  @spec call() :: OpenSbc.Site.Domain.Banner.t() | nil
  def call, do: BannerRepository.impl().active()
end
