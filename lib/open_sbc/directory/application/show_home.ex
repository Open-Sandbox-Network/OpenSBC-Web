defmodule OpenSbc.Directory.Application.ShowHome do
  @moduledoc false

  alias OpenSbc.Directory.Application.HomeReader
  alias OpenSbc.Directory.Domain.HomeSnapshot

  @mosaic_size 12
  @backdrop_size 4
  @featured_size 6
  @highest_rated_size 6
  @minimum_ratings 3
  @latest_updates_size 5

  @spec call() :: {:ok, HomeSnapshot.t()}
  def call do
    reader = HomeReader.impl()
    totals = reader.totals()

    {:ok,
     %HomeSnapshot{
       mosaic: reader.icon_mosaic(@mosaic_size),
       backdrop: reader.featured_imagery(@backdrop_size),
       sandbox_count: totals.sandboxes,
       review_count: totals.reviews,
       featured: reader.featured(@featured_size),
       highest_rated: reader.highest_rated(@minimum_ratings, @highest_rated_size),
       latest_updates: reader.latest_updates(@latest_updates_size)
     }}
  end
end
