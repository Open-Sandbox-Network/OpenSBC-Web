defmodule OpenSbcWeb.Plugs.SiteBanner do
  @moduledoc false

  import Plug.Conn

  alias OpenSbc.Site.Application.ShowActiveBanner

  def init(options), do: options

  def call(conn, _options), do: assign(conn, :site_banner, ShowActiveBanner.call())
end
