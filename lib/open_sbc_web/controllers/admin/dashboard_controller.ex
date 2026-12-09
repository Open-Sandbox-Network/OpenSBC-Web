defmodule OpenSbcWeb.Admin.DashboardController do
  @moduledoc false

  use OpenSbcWeb, :controller

  import OpenSbcWeb.Admin.ControllerSupport, only: [refuse: 2]

  alias OpenSbc.Site.Application.Admin.ShowDashboard

  def index(conn, _params) do
    case ShowDashboard.call(conn.assigns.viewer) do
      {:ok, counts} ->
        conn
        |> put_page(page_title: "Administration")
        |> render(:index, counts: counts)

      {:error, reason} ->
        refuse(conn, reason)
    end
  end
end
