defmodule OpenSbcWeb.NewsController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Site.Application.{ListNewsPosts, ShowNewsPost}

  def index(conn, _params) do
    conn
    |> put_page(
      page_title: "News",
      page_description: "News from the OpenSBC project.",
      section: :news,
      canonical_path: ~p"/news"
    )
    |> render(:index, posts: ListNewsPosts.call())
  end

  def show(conn, %{"slug" => slug}) do
    case ShowNewsPost.call(slug) do
      {:ok, post} ->
        conn
        |> put_page(
          page_title: post.title,
          page_description: post.summary,
          section: :news,
          canonical_path: ~p"/news/#{post.slug}",
          og_type: "article"
        )
        |> render(:show, post: post)

      {:error, :not_found} ->
        not_found(conn)
    end
  end
end
