defmodule OpenSbc.Directory.Domain.Leaderboard do
  @moduledoc false

  alias OpenSbc.Directory.Domain.LeaderboardEntry

  @prior_weight 5
  @minimum_ratings 5

  @type order :: :highest | :lowest

  @type rated_sandbox :: %{
          id: pos_integer(),
          slug: String.t(),
          name: String.t(),
          icon_file: String.t() | nil,
          rating_sum: non_neg_integer(),
          rating_count: non_neg_integer(),
          review_count: non_neg_integer()
        }

  @spec minimum_ratings() :: pos_integer()
  def minimum_ratings, do: @minimum_ratings

  @spec order(term()) :: order()
  def order("lowest"), do: :lowest
  def order(_value), do: :highest

  @serious_review_length 100

  @type basis :: :all | :serious

  @spec basis(term()) :: basis()
  def basis("serious"), do: :serious
  def basis(_value), do: :all

  @spec serious_review_length() :: pos_integer()
  def serious_review_length, do: @serious_review_length

  @spec qualifies?(non_neg_integer()) :: boolean()
  def qualifies?(rating_count), do: rating_count >= @minimum_ratings

  @spec mean_rating([rated_sandbox()]) :: float() | nil
  def mean_rating(sandboxes) do
    {rating_sum, rating_count} =
      Enum.reduce(sandboxes, {0, 0}, fn sandbox, {sum, count} ->
        {sum + sandbox.rating_sum, count + sandbox.rating_count}
      end)

    if rating_count > 0, do: rating_sum / rating_count
  end

  @spec weighted_score(non_neg_integer(), non_neg_integer(), float()) :: float()
  def weighted_score(rating_sum, rating_count, mean_rating) do
    (@prior_weight * mean_rating + rating_sum) / (@prior_weight + rating_count)
  end

  @spec standing(float(), non_neg_integer(), order()) :: float()
  def standing(weighted_average, rating_count, :highest),
    do: weighted_average * :math.log2(rating_count + 1)

  def standing(weighted_average, rating_count, :lowest),
    do: (6 - weighted_average) * :math.log2(rating_count + 1)

  @spec rank([rated_sandbox()], order()) :: [LeaderboardEntry.t()]
  def rank(sandboxes, order) do
    case mean_rating(sandboxes) do
      nil ->
        []

      mean ->
        sandboxes
        |> Enum.filter(&qualifies?(&1.rating_count))
        |> Enum.map(fn sandbox ->
          average = weighted_score(sandbox.rating_sum, sandbox.rating_count, mean)
          {sandbox, average, standing(average, sandbox.rating_count, order)}
        end)
        |> Enum.sort_by(fn {sandbox, _average, standing} ->
          {-standing, -sandbox.rating_count, sandbox.name, sandbox.id}
        end)
        |> Enum.with_index(1)
        |> Enum.map(fn {{sandbox, average, _standing}, rank} -> entry(sandbox, average, rank) end)
    end
  end

  defp entry(sandbox, score, rank) do
    %LeaderboardEntry{
      rank: rank,
      id: sandbox.id,
      slug: sandbox.slug,
      name: sandbox.name,
      icon_file: sandbox.icon_file,
      weighted_score: score,
      average_rating: sandbox.rating_sum / sandbox.rating_count,
      rating_count: sandbox.rating_count,
      review_count: sandbox.review_count
    }
  end
end
