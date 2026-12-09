defmodule OpenSbcWeb.LeaderboardHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.DirectoryComponents, only: [count_label: 3, format_count: 1]

  alias OpenSbc.Directory.Domain.Leaderboard
  alias OpenSbcWeb.MediaUrls

  embed_templates "leaderboard_html/*"

  @spec lede(Leaderboard.basis(), pos_integer(), pos_integer()) :: String.t()
  def lede(:all, minimum_ratings, _review_length) do
    "Sandboxes with #{minimum_ratings} or more ratings, ranked by rating and number of ratings."
  end

  def lede(:serious, minimum_ratings, review_length) do
    "Counting only written reviews of #{review_length}+ characters. " <>
      "Sandboxes with #{minimum_ratings} or more of them."
  end

  @spec leaderboard_path(Leaderboard.order(), Leaderboard.basis()) :: String.t()
  def leaderboard_path(order, basis) do
    case leaderboard_params(order, basis) do
      params when map_size(params) == 0 -> ~p"/index/leaderboard"
      params -> ~p"/index/leaderboard?#{params}"
    end
  end

  @spec leaderboard_params(Leaderboard.order(), Leaderboard.basis()) ::
          %{optional(String.t()) => String.t()}
  def leaderboard_params(order, basis) do
    %{}
    |> then(&if(order == :lowest, do: Map.put(&1, "order", "lowest"), else: &1))
    |> then(&if(basis == :serious, do: Map.put(&1, "reviews", "serious"), else: &1))
  end

  @spec count_heading(Leaderboard.basis()) :: String.t()
  def count_heading(:all), do: "Ratings"
  def count_heading(:serious), do: "Serious reviews"

  @spec caption(Leaderboard.order()) :: String.t()
  def caption(:highest), do: "Sandboxes, highest rated first"
  def caption(:lowest), do: "Sandboxes, lowest rated first"

  @spec previous_label(Leaderboard.order()) :: String.t()
  def previous_label(:highest), do: "Higher rated"
  def previous_label(:lowest), do: "Lower rated"

  @spec next_label(Leaderboard.order()) :: String.t()
  def next_label(:highest), do: "Lower rated"
  def next_label(:lowest), do: "Higher rated"
end
