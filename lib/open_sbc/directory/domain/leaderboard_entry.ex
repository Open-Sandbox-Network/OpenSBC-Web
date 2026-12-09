defmodule OpenSbc.Directory.Domain.LeaderboardEntry do
  @moduledoc false

  @enforce_keys [
    :rank,
    :id,
    :slug,
    :name,
    :weighted_score,
    :average_rating,
    :rating_count,
    :review_count
  ]
  defstruct [
    :rank,
    :id,
    :slug,
    :name,
    :icon_file,
    :weighted_score,
    :average_rating,
    :rating_count,
    :review_count
  ]

  @type t :: %__MODULE__{
          rank: pos_integer(),
          id: pos_integer(),
          slug: String.t(),
          name: String.t(),
          icon_file: String.t() | nil,
          weighted_score: float(),
          average_rating: float(),
          rating_count: pos_integer(),
          review_count: non_neg_integer()
        }
end
