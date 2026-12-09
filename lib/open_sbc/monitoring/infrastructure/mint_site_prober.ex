defmodule OpenSbc.Monitoring.Infrastructure.MintSiteProber do
  @moduledoc false

  @behaviour OpenSbc.Monitoring.Application.SiteProber

  alias OpenSbc.Input.Domain.HtmlText
  alias OpenSbc.Monitoring.Domain.Probe
  alias OpenSbc.Protection.Infrastructure.PublicHttp

  @max_body_bytes 524_288
  @headers [
    {"user-agent", "OpenSBC-StatusCheck (+https://open-sbc.org)"},
    {"accept", "text/html,*/*;q=0.8"},
    {"accept-encoding", "identity"},
    {"connection", "close"}
  ]

  @impl true
  def probe(url, timeout_ms) do
    started = System.monotonic_time(:millisecond)
    deadline = started + timeout_ms

    case PublicHttp.open(url, deadline) do
      {:ok, conn, target} ->
        {result, conn} = request(conn, target, deadline, started)
        Mint.HTTP.close(conn)
        result

      {:error, failure} ->
        {:error, failure}
    end
  end

  defp request(conn, target, deadline, started) do
    case Mint.HTTP.request(conn, "GET", target.path, @headers, nil) do
      {:ok, conn, reference} ->
        receive_response(
          conn,
          reference,
          %{status: nil, read_body: false, body: [], size: 0},
          deadline,
          started
        )

      {:error, conn, error} ->
        {{:error, PublicHttp.failure(error)}, conn}
    end
  end

  defp receive_response(conn, reference, response, deadline, started) do
    case PublicHttp.remaining(deadline) do
      0 ->
        {finish(response, started, :timeout), conn}

      remaining ->
        case Mint.HTTP.recv(conn, 0, remaining) do
          {:ok, conn, parts} ->
            case collect(parts, reference, response) do
              {:more, response} -> receive_response(conn, reference, response, deadline, started)
              {:done, response} -> {finish(response, started, :done), conn}
            end

          {:error, conn, error, _parts} ->
            {finish(response, started, PublicHttp.failure(error)), conn}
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

      response.status == 200 and html?(headers) ->
        collect(rest, reference, %{response | read_body: true})

      true ->
        {:done, response}
    end
  end

  defp collect([{:data, reference, data} | rest], reference, response) do
    response = %{response | body: [response.body, data], size: response.size + byte_size(data)}

    if response.size >= @max_body_bytes,
      do: {:done, response},
      else: collect(rest, reference, response)
  end

  defp collect([{:done, reference} | _rest], reference, response), do: {:done, response}
  defp collect([_other | rest], reference, response), do: collect(rest, reference, response)

  defp finish(%{status: nil}, _started, failure) when is_atom(failure) and failure != :done,
    do: {:error, failure}

  defp finish(%{status: nil}, _started, _reason), do: {:error, :protocol}

  defp finish(response, started, _reason) do
    {:ok,
     %{
       status: response.status,
       response_ms: System.monotonic_time(:millisecond) - started,
       maintenance: response.read_body and maintenance?(response.body)
     }}
  end

  defp maintenance?(body) do
    html = body |> IO.iodata_to_binary() |> String.replace_invalid("")
    Probe.maintenance?(HtmlText.title(html), HtmlText.visible(html))
  end

  defp html?(headers) do
    Enum.any?(headers, fn {key, value} ->
      String.downcase(key) == "content-type" and String.contains?(String.downcase(value), "html")
    end)
  end
end
