defmodule OpenSbc.Directory.Domain.Listings.ListingSlug do
  @moduledoc false

  alias OpenSbc.Directory.Domain.Naming

  @reserved ["new"]

  @spec generate(String.t(), (String.t() -> boolean())) :: String.t()
  def generate(name, taken?) do
    Naming.unique_slug(name, fn candidate -> candidate in @reserved or taken?.(candidate) end)
  end
end
