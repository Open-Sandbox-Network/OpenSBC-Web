defmodule OpenSbcWeb.Plugs.StripeRawBodyReader do
  @moduledoc false

  def read_body(conn, options) do
    case Plug.Conn.read_body(conn, options) do
      {:ok, body, conn} ->
        {:ok, body, store_chunk(conn, body, true)}

      {:more, body, conn} ->
        {:more, body, store_chunk(conn, body, false)}

      other ->
        other
    end
  end

  defp store_chunk(%Plug.Conn{request_path: "/stripe/webhook"} = conn, chunk, complete?) do
    chunks = [chunk | Map.get(conn.private, :stripe_raw_body_chunks, [])]

    if complete? do
      Plug.Conn.put_private(
        conn,
        :stripe_raw_body,
        chunks |> Enum.reverse() |> IO.iodata_to_binary()
      )
    else
      Plug.Conn.put_private(conn, :stripe_raw_body_chunks, chunks)
    end
  end

  defp store_chunk(conn, _chunk, _complete?), do: conn
end
