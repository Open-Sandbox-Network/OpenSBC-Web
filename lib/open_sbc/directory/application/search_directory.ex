defmodule OpenSbc.Directory.Application.SearchDirectory do
  @moduledoc false

  alias OpenSbc.Directory.Application.DirectoryReader
  alias OpenSbc.Directory.Domain.{DirectoryEntry, DirectoryQuery}

  @technology_options 30

  @type result :: %{
          query: DirectoryQuery.t(),
          entries: [DirectoryEntry.t()],
          total: non_neg_integer(),
          has_more: boolean(),
          technologies: [DirectoryReader.technology_option()]
        }

  @spec call(map()) :: {:ok, result()}
  def call(params) when is_map(params) do
    query = DirectoryQuery.from_params(params)
    reader = DirectoryReader.impl()
    total = reader.count(query)
    entries = if total == 0, do: [], else: reader.search(query, DirectoryQuery.limit(query))

    {:ok,
     %{
       query: query,
       entries: entries,
       total: total,
       has_more: DirectoryQuery.more?(query, total),
       technologies: reader.technology_options(@technology_options, query.technologies)
     }}
  end
end
