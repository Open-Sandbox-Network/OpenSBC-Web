defmodule OpenSbc.Site.Application.NewsCatalogue do
  @moduledoc false

  alias OpenSbc.Site.Domain.NewsPost

  @callback all() :: [NewsPost.t()]
  @callback fetch(slug :: String.t()) :: {:ok, NewsPost.t()} | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
