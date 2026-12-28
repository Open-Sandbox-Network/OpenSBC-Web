defmodule OpenSbcWeb.Plugs.PageContext do
  @moduledoc false

  import Plug.Conn

  alias OpenSbc.FeatureFlags.Application.FeatureFlags

  @themes ["light", "dark"]

  def init(options), do: options

  def call(conn, _options) do
    conn = fetch_cookies(conn)

    conn
    |> assign(:theme, theme(conn.cookies["theme"]))
    |> assign(:current_path, current_path(conn))
    |> assign(:support_portal_available, FeatureFlags.enabled?("support_portal"))
  end

  def theme_cookie, do: "theme"
  def themes, do: @themes

  defp theme(value) when value in @themes, do: value
  defp theme(_value), do: nil

  defp current_path(%Plug.Conn{request_path: path, query_string: ""}), do: path
  defp current_path(%Plug.Conn{request_path: path, query_string: query}), do: path <> "?" <> query
end
