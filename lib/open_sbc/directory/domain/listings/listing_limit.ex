defmodule OpenSbc.Directory.Domain.Listings.ListingLimit do
  @moduledoc false

  @default_limit 3
  @maximum_limit 100

  @type quota :: %{
          used: non_neg_integer(),
          limit: non_neg_integer(),
          remaining: non_neg_integer()
        }

  @spec effective(integer() | nil) :: non_neg_integer()
  def effective(limit) when is_integer(limit) and limit >= 0, do: min(limit, @maximum_limit)
  def effective(_limit), do: @default_limit

  @spec remaining(integer() | nil, integer()) :: non_neg_integer()
  def remaining(limit, owned), do: max(0, effective(limit) - max(0, owned))

  @spec capacity?(integer() | nil, integer()) :: boolean()
  def capacity?(limit, owned), do: remaining(limit, owned) > 0

  @spec quota(integer() | nil, non_neg_integer()) :: quota()
  def quota(limit, owned),
    do: %{used: owned, limit: effective(limit), remaining: remaining(limit, owned)}
end
