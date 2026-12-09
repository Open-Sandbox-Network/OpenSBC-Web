defmodule OpenSbc.Reviews.Domain.ReviewEmbed do
  @moduledoc false

  alias OpenSbc.Reviews.Domain.Review

  @default_limit 3
  @max_limit 10

  @enforce_keys [:sandbox_id, :slug, :name]
  defstruct [
    :sandbox_id,
    :slug,
    :name,
    :icon_file,
    :average_rating,
    rating_count: 0,
    review_count: 0,
    reviews: []
  ]

  @type palette :: String.t()

  @type t :: %__MODULE__{
          sandbox_id: pos_integer(),
          slug: String.t(),
          name: String.t(),
          icon_file: String.t() | nil,
          average_rating: float() | nil,
          rating_count: non_neg_integer(),
          review_count: non_neg_integer(),
          reviews: [Review.t()]
        }

  @spec palette(term()) :: palette()
  def palette("light"), do: "light"
  def palette(_theme), do: "dark"

  @spec limit(term()) :: 1..10
  def limit(value) when is_binary(value) and byte_size(value) <= 12 do
    case Integer.parse(String.trim(value)) do
      {0, ""} -> @default_limit
      {limit, ""} -> limit |> max(1) |> min(@max_limit)
      _ -> @default_limit
    end
  end

  def limit(_value), do: @default_limit
end
