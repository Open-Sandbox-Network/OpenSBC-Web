defmodule OpenSbcWeb.Plugs.Viewer do
  @moduledoc false

  import Plug.Conn
  import Phoenix.Controller

  alias OpenSbc.Accounts.Application.{EndSession, IdentifySession, StartSession}
  alias OpenSbc.Accounts.Domain.Viewer

  @session_key "session_token"

  def init(action), do: action

  def call(conn, :fetch), do: fetch_viewer(conn)
  def call(conn, :require_signed_in), do: require_signed_in(conn)
  def call(conn, :require_signed_out), do: require_signed_out(conn)
  def call(conn, :require_staff), do: require_staff(conn)
  def call(conn, :require_owner), do: require_owner(conn)

  def fetch_viewer(conn) do
    case IdentifySession.call(get_session(conn, @session_key)) do
      {:ok, viewer} -> assign(conn, :viewer, viewer)
      {:error, :not_found} -> assign(conn, :viewer, nil)
    end
  end

  def require_signed_in(%Plug.Conn{assigns: %{viewer: %Viewer{}}} = conn), do: conn

  def require_signed_in(conn) do
    return_to = if conn.method == "GET", do: conn.assigns[:current_path], else: nil

    conn
    |> put_session("return_to", return_to)
    |> put_flash(:error, "Sign in to continue.")
    |> redirect(to: "/sign-in")
    |> halt()
  end

  def require_signed_out(%Plug.Conn{assigns: %{viewer: %Viewer{}}} = conn) do
    conn |> redirect(to: "/") |> halt()
  end

  def require_signed_out(conn), do: conn

  def require_staff(conn) do
    conn = require_signed_in(conn)

    cond do
      conn.halted -> conn
      Viewer.staff?(conn.assigns.viewer) -> conn
      true -> OpenSbcWeb.ControllerHelpers.forbidden(conn)
    end
  end

  def require_owner(conn) do
    conn = require_signed_in(conn)

    cond do
      conn.halted -> conn
      Viewer.owner?(conn.assigns.viewer) -> conn
      true -> OpenSbcWeb.ControllerHelpers.forbidden(conn)
    end
  end

  def sign_in(conn, user_id) do
    {:ok, token} = StartSession.call(user_id)
    return_to = get_session(conn, "return_to")

    conn
    |> configure_session(renew: true)
    |> clear_session()
    |> put_session(@session_key, token)
    |> put_session("live_socket_id", "viewer:#{user_id}")
    |> redirect(to: OpenSbcWeb.ControllerHelpers.local_path(return_to, "/"))
  end

  def sign_out(conn) do
    EndSession.call(get_session(conn, @session_key))

    if live_socket_id = get_session(conn, "live_socket_id") do
      OpenSbcWeb.Endpoint.broadcast(live_socket_id, "disconnect", %{})
    end

    conn
    |> configure_session(renew: true)
    |> clear_session()
  end

  def session_token(conn), do: get_session(conn, @session_key)

  def on_mount(:default, _params, session, socket) do
    viewer =
      case IdentifySession.call(session[@session_key]) do
        {:ok, viewer} -> viewer
        {:error, :not_found} -> nil
      end

    {:cont, Phoenix.Component.assign(socket, :viewer, viewer)}
  end
end
