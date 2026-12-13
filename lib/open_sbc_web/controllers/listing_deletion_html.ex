defmodule OpenSbcWeb.ListingDeletionHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Directory.Domain.Listings.ListingDeletion

  embed_templates "listing_deletion_html/*"

  @spec reason_limit() :: pos_integer()
  def reason_limit, do: ListingDeletion.reason_limit()
end
