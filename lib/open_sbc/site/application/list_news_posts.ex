defmodule OpenSbc.Site.Application.ListNewsPosts do
  @moduledoc false

  alias OpenSbc.Site.Application.NewsCatalogue
  alias OpenSbc.Site.Domain.NewsPost

  @spec call() :: [NewsPost.t()]
  def call, do: NewsCatalogue.impl().all()
end
