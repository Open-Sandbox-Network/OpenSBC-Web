defmodule OpenSbc.Site.Application.ShowNewsPost do
  @moduledoc false

  alias OpenSbc.Site.Application.NewsCatalogue
  alias OpenSbc.Site.Domain.NewsPost

  @spec call(term()) :: {:ok, NewsPost.t()} | {:error, :not_found}
  def call(slug) when is_binary(slug), do: NewsCatalogue.impl().fetch(slug)
  def call(_slug), do: {:error, :not_found}
end
