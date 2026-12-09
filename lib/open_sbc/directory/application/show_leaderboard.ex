defmodule OpenSbc.Directory.Application.ShowLeaderboard do
  @moduledoc false

  alias OpenSbc.Directory.Application.LeaderboardReader
  alias OpenSbc.Directory.Domain.{Leaderboard, LeaderboardEntry}

  @page_size 25

  @type result :: %{
          order: Leaderboard.order(),
          basis: Leaderboard.basis(),
          entries: [LeaderboardEntry.t()],
          total: non_neg_integer(),
          page: pos_integer(),
          has_next: boolean(),
          minimum_ratings: pos_integer(),
          serious_review_length: pos_integer()
        }

  @spec call(term(), term(), pos_integer()) :: {:ok, result()}
  def call(order_param, basis_param, page) when is_integer(page) and page >= 1 do
    order = Leaderboard.order(order_param)
    basis = Leaderboard.basis(basis_param)

    ranked =
      Leaderboard.rank(LeaderboardReader.impl().rated_sandboxes(minimum_length(basis)), order)

    total = length(ranked)
    offset = (page - 1) * @page_size

    {:ok,
     %{
       order: order,
       basis: basis,
       entries: Enum.slice(ranked, offset, @page_size),
       total: total,
       page: page,
       has_next: total > offset + @page_size,
       minimum_ratings: Leaderboard.minimum_ratings(),
       serious_review_length: Leaderboard.serious_review_length()
     }}
  end

  defp minimum_length(:all), do: nil
  defp minimum_length(:serious), do: Leaderboard.serious_review_length()
end
