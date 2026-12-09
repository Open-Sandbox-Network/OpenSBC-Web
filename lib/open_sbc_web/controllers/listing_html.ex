defmodule OpenSbcWeb.ListingHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.ManageComponents

  alias OpenSbc.Directory.Domain.Listings.Screenshot
  alias OpenSbcWeb.MediaUrls

  embed_templates "listing_html/*"
end
