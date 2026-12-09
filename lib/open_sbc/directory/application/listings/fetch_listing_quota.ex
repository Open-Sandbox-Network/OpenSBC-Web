defmodule OpenSbc.Directory.Application.Listings.FetchListingQuota do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.Listings.ListingRepository
  alias OpenSbc.Directory.Domain.Listings.ListingLimit

  @spec call(Viewer.t()) :: {:ok, ListingLimit.quota()}
  def call(%Viewer{} = viewer) do
    owned = ListingRepository.impl().owned_count(viewer.id)
    {:ok, ListingLimit.quota(viewer.listing_limit, owned)}
  end
end
