defmodule OpenSbcWeb.PageController do
  use OpenSbcWeb, :controller

  def home(conn, _params) do
    case OpenSbcWeb.LegacyRedirectController.directory_redirect(conn) do
      {:ok, index_path} ->
        conn
        |> put_status(301)
        |> redirect(to: index_path)

      :none ->
        {:ok, home} = OpenSbc.Directory.Application.ShowHome.call()

        sponsored_ads =
          OpenSbc.Advertising.Application.Promotions.featured("sandbox") ++
            OpenSbc.Advertising.Application.Promotions.featured("update")

        house_ads = OpenSbc.Advertising.Application.HousePromotions.featured("home")

        conn
        |> put_page(section: :home, flush: true, canonical_path: "/")
        |> render(:home, home: home, sponsored_ads: sponsored_ads, house_ads: house_ads)
    end
  end

  def platform(conn, _params) do
    conn
    |> put_page(
      section: :platform,
      page_title: "Platform",
      page_description:
        "OpenSBC is a free, open-source UGC platform for running your own sandbox community without a full engineering team.",
      canonical_path: "/platform"
    )
    |> render(:platform_soon)
  end

  def community(conn, _params) do
    conn
    |> put_page(
      section: :community,
      page_title: "Community",
      page_description: "Join the OpenSBC Discord, review sandboxes or contribute code.",
      canonical_path: "/community"
    )
    |> render(:community)
  end

  def terms(conn, _params) do
    conn
    |> put_page(page_title: "Terms of use", canonical_path: "/terms")
    |> render(:terms)
  end

  def privacy(conn, _params) do
    conn
    |> put_page(page_title: "Privacy", canonical_path: "/privacy")
    |> render(:privacy)
  end
end
