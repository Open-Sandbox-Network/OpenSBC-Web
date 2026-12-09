defmodule OpenSbc.Directory.Application.DirectoryReader do
  @moduledoc false

  alias OpenSbc.Directory.Domain.{DirectoryEntry, DirectoryQuery}

  @type technology_option :: %{slug: String.t(), name: String.t(), count: non_neg_integer()}

  @callback search(DirectoryQuery.t(), limit :: pos_integer()) :: [DirectoryEntry.t()]
  @callback count(DirectoryQuery.t()) :: non_neg_integer()
  @callback technology_options(limit :: pos_integer(), selected :: [String.t()]) ::
              [technology_option()]

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
