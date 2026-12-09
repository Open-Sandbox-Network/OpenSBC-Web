defmodule OpenSbc.Directory.Domain.DirectoryEntry do
  @moduledoc false

  @enforce_keys [:id, :slug, :name]
  defstruct [
    :id,
    :slug,
    :name,
    :description,
    :icon_file,
    :average_rating,
    :access_stage,
    :dimension,
    :site_state,
    rating_count: 0,
    review_count: 0,
    verified: false,
    featured: false
  ]

  @type t :: %__MODULE__{
          id: pos_integer(),
          slug: String.t(),
          name: String.t(),
          description: String.t() | nil,
          icon_file: String.t() | nil,
          average_rating: float() | nil,
          access_stage: String.t(),
          dimension: String.t(),
          rating_count: non_neg_integer(),
          review_count: non_neg_integer(),
          verified: boolean(),
          featured: boolean(),
          site_state: :up | :down | nil
        }
end
