defmodule OpenSbcWeb.ClientAddress do
  @moduledoc false

  @spec ip(Plug.Conn.t()) :: String.t()
  def ip(%Plug.Conn{remote_ip: remote_ip} = conn) do
    if private?(remote_ip) do
      case Plug.Conn.get_req_header(conn, "x-forwarded-for") do
        [header | _] ->
          header |> String.split(",") |> List.last() |> String.trim() |> valid_or(remote_ip)

        [] ->
          format(remote_ip)
      end
    else
      format(remote_ip)
    end
  end

  @spec user_agent(Plug.Conn.t()) :: String.t() | nil
  def user_agent(conn) do
    case Plug.Conn.get_req_header(conn, "user-agent") do
      [agent | _] -> String.slice(agent, 0, 255)
      [] -> nil
    end
  end

  defp valid_or(candidate, fallback) do
    case :inet.parse_address(String.to_charlist(candidate)) do
      {:ok, address} -> format(address)
      {:error, _} -> format(fallback)
    end
  end

  defp format(address), do: address |> :inet.ntoa() |> to_string()

  defp private?({10, _, _, _}), do: true
  defp private?({172, second, _, _}) when second in 16..31, do: true
  defp private?({192, 168, _, _}), do: true
  defp private?({127, _, _, _}), do: true
  defp private?({100, second, _, _}) when second in 64..127, do: true
  defp private?({0, 0, 0, 0, 0, 0, 0, 1}), do: true
  defp private?({first, _, _, _, _, _, _, _}) when first in 0xFC00..0xFDFF, do: true
  defp private?(_address), do: false
end
