defmodule OpenSbcWeb.ThemeController do
  use OpenSbcWeb, :controller

  alias OpenSbcWeb.Plugs.PageContext

  @one_year 60 * 60 * 24 * 365

  def update(conn, %{"theme" => theme} = params) do
    conn =
      if theme in PageContext.themes() do
        put_resp_cookie(conn, PageContext.theme_cookie(), theme,
          max_age: @one_year,
          same_site: "Lax",
          http_only: true,
          secure: conn.scheme == :https
        )
      else
        conn
      end

    redirect(conn, to: local_path(params["return_to"]))
  end

  def update(conn, params), do: redirect(conn, to: local_path(params["return_to"]))
end
