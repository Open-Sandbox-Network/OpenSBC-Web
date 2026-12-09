defmodule OpenSbcWeb.SettingsController do
  @moduledoc false

  use OpenSbcWeb, :controller

  def index(conn, _params) do
    conn
    |> put_page(page_title: "Settings")
    |> render(:index)
  end
end
