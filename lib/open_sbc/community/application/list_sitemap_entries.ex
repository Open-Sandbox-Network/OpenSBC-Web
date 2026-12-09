defmodule OpenSbc.Community.Application.ListSitemapEntries do
  @moduledoc false

  alias OpenSbc.Community.Application.SitemapReader
  alias OpenSbc.Site.Application.ListNewsPosts

  @limit_per_kind 10_000

  @spec call() :: %{sandboxes: list(), technologies: list(), jobs: list(), news: list()}
  def call do
    reader = SitemapReader.impl()

    %{
      sandboxes: reader.published_sandboxes(@limit_per_kind),
      technologies: reader.used_technologies(@limit_per_kind),
      jobs: reader.open_jobs(Date.utc_today(), @limit_per_kind),
      news: ListNewsPosts.call()
    }
  end
end
