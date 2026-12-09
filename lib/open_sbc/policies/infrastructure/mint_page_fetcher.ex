defmodule OpenSbc.Policies.Infrastructure.MintPageFetcher do
  @moduledoc false

  @behaviour OpenSbc.Policies.Application.PageFetcher

  alias OpenSbc.Protection.Infrastructure.PublicHttp

  @max_redirects 5
  @max_body_bytes 2_000_000
  @headers [
    {"user-agent", "OpenSBC-PolicySnapshot (+https://open-sbc.org)"},
    {"accept", "text/html,text/plain;q=0.9"},
    {"accept-encoding", "identity"},
    {"connection", "close"}
  ]

  @impl true
  def fetch(url, timeout_ms) do
    follow(url, System.monotonic_time(:millisecond) + timeout_ms, @max_redirects)
  end

  defp follow(_url, _deadline, -1), do: {:error, :too_many_redirects}

  defp follow(url, deadline, redirects_left) do
    case PublicHttp.open(url, deadline) do
      {:ok, conn, target} ->
        {result, conn} = request(conn, target, deadline)
        Mint.HTTP.close(conn)

        case result do
          {:redirect, location} ->
            follow(URI.merge(url, location) |> URI.to_string(), deadline, redirects_left - 1)

          {:ok, body} ->
            {:ok, %{url: url, body: body}}

          {:error, failure} ->
            {:error, failure}
        end

      {:error, failure} ->
        {:error, failure}
    end
  end

  defp request(conn, target, deadline) do
    case Mint.HTTP.request(conn, "GET", target.path, @headers, nil) do
      {:ok, conn, reference} ->
        receive_response(
          conn,
          reference,
          %{status: nil, headers: [], body: [], size: 0},
          deadline
        )

      {:error, conn, error} ->
        {{:error, PublicHttp.failure(error)}, conn}
    end
  end

  defp receive_response(conn, reference, response, deadline) do
    case PublicHttp.remaining(deadline) do
      0 ->
        {{:error, :timeout}, conn}

      remaining ->
        case Mint.HTTP.recv(conn, 0, remaining) do
          {:ok, conn, parts} ->
            case collect(parts, reference, response) do
              {:more, response} -> receive_response(conn, reference, response, deadline)
              {:done, result} -> {result, conn}
            end

          {:error, conn, error, _parts} ->
            {{:error, PublicHttp.failure(error)}, conn}
        end
    end
  end

  defp collect([], _reference, response), do: {:more, response}

  defp collect([{:status, reference, status} | rest], reference, response),
    do: collect(rest, reference, %{response | status: status})

  defp collect([{:headers, reference, headers} | rest], reference, response) do
    cond do
      response.status in 100..199 ->
        collect(rest, reference, %{response | status: nil})

      response.status in [301, 302, 303, 307, 308] ->
        case header(headers, "location") do
          nil -> {:done, {:error, {:status, response.status}}}
          location -> {:done, {:redirect, location}}
        end

      response.status != 200 ->
        {:done, {:error, {:status, response.status}}}

      not readable?(header(headers, "content-type")) ->
        {:done, {:error, :not_html}}

      true ->
        collect(rest, reference, %{response | headers: headers})
    end
  end

  defp collect([{:data, reference, data} | rest], reference, response) do
    size = response.size + byte_size(data)

    if size > @max_body_bytes,
      do: {:done, {:error, :too_large}},
      else: collect(rest, reference, %{response | body: [response.body, data], size: size})
  end

  defp collect([{:done, reference} | _rest], reference, response),
    do: {:done, {:ok, response.body |> IO.iodata_to_binary() |> String.replace_invalid("")}}

  defp collect([{:error, reference, error} | _rest], reference, _response),
    do: {:done, {:error, PublicHttp.failure(error)}}

  defp collect([_other | rest], reference, response), do: collect(rest, reference, response)

  defp readable?(nil), do: true

  defp readable?(content_type) do
    type = content_type |> String.downcase() |> String.split(";") |> List.first() |> String.trim()
    type in ["text/html", "application/xhtml+xml", "text/plain"]
  end

  defp header(headers, name) do
    Enum.find_value(headers, fn {key, value} -> if String.downcase(key) == name, do: value end)
  end
end
