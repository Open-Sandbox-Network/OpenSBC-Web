defmodule OpenSbc.Directory.Domain.HomeSnapshot do
  @moduledoc false

  alias OpenSbc.Directory.Domain.DirectoryEntry

  defstruct mosaic: [],
            backdrop: [],
            featured: [],
            highest_rated: [],
            latest_updates: [],
            sandbox_count: 0,
            review_count: 0

  @type update :: %{
          id: pos_integer(),
          title: String.t(),
          at: DateTime.t(),
          sandbox_slug: String.t(),
          sandbox_name: String.t(),
          sandbox_icon_file: String.t() | nil
        }

  @type t :: %__MODULE__{
          mosaic: [DirectoryEntry.t()],
          backdrop: [String.t()],
          featured: [DirectoryEntry.t()],
          highest_rated: [DirectoryEntry.t()],
          latest_updates: [update()],
          sandbox_count: non_neg_integer(),
          review_count: non_neg_integer()
        }
end
