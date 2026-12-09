defmodule OpenSbc.Directory.Application.HomeReader do
  @moduledoc false

  alias OpenSbc.Directory.Domain.{DirectoryEntry, HomeSnapshot}

  @callback icon_mosaic(limit :: pos_integer()) :: [DirectoryEntry.t()]
  @callback totals() :: %{sandboxes: non_neg_integer(), reviews: non_neg_integer()}
  @callback featured(limit :: pos_integer()) :: [DirectoryEntry.t()]
  @callback featured_imagery(limit :: pos_integer()) :: [String.t()]
  @callback highest_rated(minimum_ratings :: pos_integer(), limit :: pos_integer()) ::
              [DirectoryEntry.t()]
  @callback latest_updates(limit :: pos_integer()) :: [HomeSnapshot.update()]

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
