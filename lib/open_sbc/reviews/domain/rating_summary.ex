defmodule OpenSbc.Reviews.Domain.RatingSummary do
  @moduledoc false

  @stars [5, 4, 3, 2, 1]

  defstruct average: nil,
            rating_count: 0,
            review_count: 0,
            distribution: %{5 => 0, 4 => 0, 3 => 0, 2 => 0, 1 => 0}

  @type t :: %__MODULE__{
          average: float() | nil,
          rating_count: non_neg_integer(),
          review_count: non_neg_integer(),
          distribution: %{pos_integer() => non_neg_integer()}
        }

  @spec new(float() | nil, non_neg_integer(), non_neg_integer(), map()) :: t()
  def new(average, rating_count, review_count, distribution) do
    %__MODULE__{
      average: average,
      rating_count: rating_count,
      review_count: review_count,
      distribution: Map.new(@stars, &{&1, Map.get(distribution, &1, 0)})
    }
  end

  @spec stars() :: [pos_integer()]
  def stars, do: @stars

  @spec count(t(), pos_integer()) :: non_neg_integer()
  def count(%__MODULE__{distribution: distribution}, star), do: Map.get(distribution, star, 0)

  @spec share(t(), pos_integer()) :: 0..100
  def share(%__MODULE__{rating_count: 0}, _star), do: 0

  def share(%__MODULE__{rating_count: total} = summary, star) do
    summary |> count(star) |> Kernel.*(100) |> Kernel./(total) |> round() |> min(100)
  end
end
