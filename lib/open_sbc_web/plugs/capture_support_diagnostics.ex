defmodule OpenSbcWeb.Plugs.CaptureSupportDiagnostics do
  @moduledoc false

  import Plug.Conn

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Support.Application.SupportRepository

  def init(options), do: options

  def call(conn, _options) do
    register_before_send(conn, fn conn ->
      case {conn.status, conn.assigns[:viewer]} do
        {status, %Viewer{id: user_id}} when status >= 500 ->
          SupportRepository.impl().record_server_error(user_id, conn.request_path, status)
          conn

        _other ->
          conn
      end
    end)
  end
end
