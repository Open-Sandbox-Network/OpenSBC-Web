defmodule OpenSbcWeb.Plugs.CaptureSupportDiagnostics do
  @moduledoc false

  import Plug.Conn

  require Logger

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Support.Application.SupportRepository

  def init(options), do: options

  def call(conn, _options) do
    register_before_send(conn, fn conn ->
      case {conn.status, conn.assigns[:viewer]} do
        {status, %Viewer{id: user_id}} when status >= 500 ->
          record_diagnostics(user_id, conn, status)

          conn

        _other ->
          conn
      end
    end)
  end

  defp diagnostic_path(conn) do
    case Phoenix.Router.route_info(
           OpenSbcWeb.Router,
           conn.method,
           conn.request_path,
           conn.host
         ) do
      %{route: route} when is_binary(route) -> route
      _unmatched -> "[unmatched route]"
    end
  end

  defp record_diagnostics(user_id, conn, status) do
    path = diagnostic_path(conn)

    case SupportRepository.impl().record_server_error(user_id, path, status) do
      :ok ->
        :ok

      {:error, reason} ->
        Logger.error("Could not record support diagnostics: #{inspect(reason)}")
    end
  rescue
    error ->
      Logger.error("Could not record support diagnostics: #{Exception.message(error)}")
  end
end
