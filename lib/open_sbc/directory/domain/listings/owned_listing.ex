defmodule OpenSbc.Directory.Domain.Listings.OwnedListing do
  @moduledoc false

  @enforce_keys [:id, :slug, :name]
  defstruct [
    :id,
    :slug,
    :name,
    :icon_file,
    published: true,
    locked: false,
    publishing_suspended: false
  ]

  @type t :: %__MODULE__{
          id: pos_integer(),
          slug: String.t(),
          name: String.t(),
          icon_file: String.t() | nil,
          published: boolean(),
          locked: boolean(),
          publishing_suspended: boolean()
        }
end
