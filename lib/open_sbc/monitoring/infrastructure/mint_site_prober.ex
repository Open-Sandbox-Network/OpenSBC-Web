defmodule OpenSbc.Monitoring.Infrastructure.MintSiteProber do
  @moduledoc false

  @behaviour OpenSbc.Monitoring.Application.SiteProber

  alias OpenSbc.Verification.Domain.{AddressPolicy, Host}

  @max_header_bytes 32_768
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

    with {:ok, target} <- target(url),
         {:ok, address} <- resolve(target.host, deadline) do
      fetch_status(target, address, deadline, started)
    end
  end

  defp target(url) do
    with {:ok, host} <- Host.from_website_url(url),
         true <- Host.public_name?(host),
         {:ok, %URI{scheme: scheme, port: port, path: path, query: query}} <- URI.new(url) do
      {:ok,
       %{
         scheme: String.to_existing_atom(scheme),
         host: host,
         port: port,
         path: request_path(path, query)
       }}
    else
      _invalid -> {:error, :invalid_address}
    end
  end

  defp request_path(path, query) do
    base = if path in [nil, ""], do: "/", else: path
    if query in [nil, ""], do: base, else: base <> "?" <> query
  end

  defp resolve(host, deadline) do
    case addresses(host, deadline - System.monotonic_time(:millisecond)) do
      [] ->
        {:error, :dns}

      addresses ->
        case Enum.filter(addresses, &AddressPolicy.public?/1) do
          [] -> {:error, :private_address}
          public -> {:ok, AddressPolicy.preferred(public)}
        end
    end
  end

  defp addresses(host, timeout_ms) do
    name = String.to_charlist(host)

    [:inet, :inet6]
    |> Enum.map(fn family -> Task.async(fn -> :inet.getaddrs(name, family) end) end)
    |> Task.yield_many(max(timeout_ms, 0))
    |> Enum.flat_map(fn
      {_task, {:ok, {:ok, found}}} ->
        found

      {task, _no_answer} ->
        Task.shutdown(task, :brutal_kill)
        []
    end)
  end

  defp fetch_status(target, address, deadline, started) do
    remaining = deadline - System.monotonic_time(:millisecond)

    transport_options =
      if tuple_size(address) == 8,
        do: [timeout: remaining, inet6: true, inet4: false],
        else: [timeout: remaining]

    case Mint.HTTP.connect(target.scheme, address, target.port,
           hostname: target.host,
           mode: :passive,
           protocols: [:http1],
           max_header_list_size: @max_header_bytes,
           transport_opts: transport_options
         ) do
      {:ok, conn} ->
        {result, conn} = request(conn, target, deadline, started)
        Mint.HTTP.close(conn)
        result

      {:error, error} ->
        {:error, failure(error)}
    end
  end

  defp request(conn, target, deadline, started) do
    case Mint.HTTP.request(conn, "GET", target.path, @headers, nil) do
      {:ok, conn, reference} -> await_status(conn, reference, deadline, started)
      {:error, conn, error} -> {{:error, failure(error)}, conn}
    end
  end

  defp await_status(conn, reference, deadline, started) do
    remaining = deadline - System.monotonic_time(:millisecond)

    if remaining <= 0 do
      {{:error, :timeout}, conn}
    else
      case Mint.HTTP.recv(conn, 0, remaining) do
        {:ok, conn, parts} ->
          case final_status(parts, reference) do
            nil ->
              await_status(conn, reference, deadline, started)

            status ->
              elapsed = System.monotonic_time(:millisecond) - started
              {{:ok, %{status: status, response_ms: elapsed}}, conn}
          end

        {:error, conn, error, _parts} ->
          {{:error, failure(error)}, conn}
      end
    end
  end

  defp final_status(parts, reference) do
    Enum.find_value(parts, fn
      {:status, ^reference, status} when status >= 200 -> status
      _other -> nil
    end)
  end

  defp failure(%Mint.TransportError{reason: :timeout}), do: :timeout
  defp failure(%Mint.TransportError{reason: {:tls_alert, _alert}}), do: :tls
  defp failure(%Mint.TransportError{reason: :econnrefused}), do: :refused
  defp failure(%Mint.TransportError{reason: :closed}), do: :closed
  defp failure(%Mint.TransportError{}), do: :connect_failed
  defp failure(%Mint.HTTPError{}), do: :protocol
  defp failure(_error), do: :connect_failed
end
