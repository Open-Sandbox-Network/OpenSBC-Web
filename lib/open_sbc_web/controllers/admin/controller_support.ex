defmodule OpenSbcWeb.Admin.ControllerSupport do
  @moduledoc false

  import Phoenix.Controller, only: [put_flash: 3, redirect: 2]
  import OpenSbcWeb.ControllerHelpers, only: [forbidden: 1, not_found: 1, local_path: 2]

  @spec finish(Plug.Conn.t(), term(), String.t(), String.t() | (term() -> String.t())) ::
          Plug.Conn.t()
  def finish(conn, {:ok, value}, to, success) do
    conn
    |> put_flash(:info, success_text(success, value))
    |> redirect(to: to)
  end

  def finish(conn, {:error, {:invalid, errors}}, to, _success) do
    conn
    |> put_flash(:error, first_message(errors))
    |> redirect(to: to)
  end

  def finish(conn, {:error, reason}, _to, _success), do: refuse(conn, reason)

  @spec refuse(Plug.Conn.t(), term()) :: Plug.Conn.t()
  def refuse(conn, :forbidden), do: forbidden(conn)
  def refuse(conn, _reason), do: not_found(conn)

  @spec first_message(term()) :: String.t()
  def first_message([{_field, message} | _rest]) when is_binary(message), do: message
  def first_message(_errors), do: "That did not work. Check the details and try again."

  @spec form_params(map(), String.t()) :: map()
  def form_params(params, key) do
    case Map.get(params, key) do
      %{} = form -> form
      _other -> %{}
    end
  end

  @spec upload_path(term()) :: String.t() | nil
  def upload_path(%Plug.Upload{path: path, filename: filename})
      when is_binary(path) and is_binary(filename) and filename != "",
      do: path

  def upload_path(_value), do: nil

  @spec return_to(map(), String.t()) :: String.t()
  def return_to(params, fallback) do
    case local_path(Map.get(params, "return_to"), fallback) do
      "/admin" <> _rest = path -> path
      _other -> fallback
    end
  end

  defp success_text(success, value) when is_function(success, 1), do: success.(value)
  defp success_text(success, _value) when is_binary(success), do: success
end
