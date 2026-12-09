defmodule OpenSbcWeb.HealthController do
  use OpenSbcWeb, :controller

  alias OpenSbc.Site.Application.CheckHealth

  def show(conn, _params) do
    case CheckHealth.call() do
      :ok -> send_resp(conn, 200, "ok")
      {:error, :database_unreachable} -> send_resp(conn, 503, "database unreachable")
    end
  end
end
