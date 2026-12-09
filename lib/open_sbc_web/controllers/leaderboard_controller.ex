defmodule OpenSbcWeb.LeaderboardController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Directory.Application.ShowLeaderboard

  def index(conn, params) do
    page = page_number(params)
    {:ok, leaderboard} = ShowLeaderboard.call(params["order"], params["reviews"], page)

    conn
    |> put_page(
      page_title: "Leaderboard",
      page_description: "The highest and lowest rated sandboxes on the OpenSBC Index.",
      section: :leaderboard,
      canonical_path:
        if(page == 1 and leaderboard.order == :highest and leaderboard.basis == :all,
          do: ~p"/index/leaderboard"
        )
    )
    |> render(:index, leaderboard)
  end
end
