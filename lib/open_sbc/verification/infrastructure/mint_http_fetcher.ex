defmodule OpenSbc.Verification.Infrastructure.MintHttpFetcher do
  @moduledoc false

  @behaviour OpenSbc.Verification.Application.HttpFetcher

  @port 443
  @max_header_bytes 32_768
  @headers [
    {"user-agent", "OpenSBC-Verifier"},
    {"accept", "application/json"},
    {"accept-encoding", "identity"},
    {"connection", "close"}
  ]

  @impl true
  def get(%{
        host: host,
        address: address,
        path: path,
        max_bytes: max_bytes,
        timeout_ms: timeout_ms
      }) do
    deadline = System.monotonic_time(:millisecond) + timeout_ms

    case connect(host, address, timeout_ms) do
      {:ok, conn} ->
        {result, conn} = request(conn, path, max_bytes, deadline)
        Mint.HTTP.close(conn)
        result

      {:error, failure} ->
        {:error, failure}
    end
  end

  defp connect(host, address, timeout_ms) do
    transport_options =
      if tuple_size(address) == 8,
        do: [timeout: timeout_ms, inet6: true, inet4: false],
        else: [timeout: timeout_ms]

    case Mint.HTTP.connect(:https, address, @port,
           hostname: host,
           mode: :passive,
           protocols: [:http1],
           max_header_list_size: @max_header_bytes,
           transport_opts: transport_options
         ) do
      {:ok, conn} -> {:ok, conn}
      {:error, error} -> {:error, failure(error)}
    end
  end

  defp request(conn, path, max_bytes, deadline) do
    case Mint.HTTP.request(conn, "GET", path, @headers, nil) do
      {:ok, conn, reference} ->
        receive_response(
          conn,
          reference,
          %{status: nil, location: nil, body: [], size: 0},
          max_bytes,
          deadline
        )

      {:error, conn, error} ->
        {{:error, failure(error)}, conn}
    end
  end

  defp receive_response(conn, reference, response, max_bytes, deadline) do
    remaining = deadline - System.monotonic_time(:millisecond)

    if remaining <= 0 do
      {{:error, :timeout}, conn}
    else
      case Mint.HTTP.recv(conn, 0, remaining) do
        {:ok, conn, parts} ->
          case collect(parts, reference, response, max_bytes) do
            {:more, response} -> receive_response(conn, reference, response, max_bytes, deadline)
            {:done, response} -> {{:ok, finish(response)}, conn}
            {:error, failure} -> {{:error, failure}, conn}
          end

        {:error, conn, error, _parts} ->
          {{:error, failure(error)}, conn}
      end
    end
  end

  defp collect([], _reference, response, _max_bytes), do: {:more, response}

  defp collect([{:status, reference, status} | rest], reference, response, max_bytes),
    do: collect(rest, reference, %{response | status: status}, max_bytes)

  defp collect([{:headers, reference, headers} | rest], reference, response, max_bytes) do
    response = %{response | location: header(headers, "location")}

    cond do
      response.status in 100..199 ->
        collect(rest, reference, %{response | status: nil}, max_bytes)

      response.status != 200 ->
        {:done, response}

      declared_length(headers) > max_bytes ->
        {:error, :too_large}

      true ->
        collect(rest, reference, response, max_bytes)
    end
  end

  defp collect([{:data, reference, data} | rest], reference, response, max_bytes) do
    size = response.size + byte_size(data)

    if size > max_bytes,
      do: {:error, :too_large},
      else:
        collect(rest, reference, %{response | body: [response.body, data], size: size}, max_bytes)
  end

  defp collect([{:done, reference} | _rest], reference, response, _max_bytes),
    do: {:done, response}

  defp collect([{:error, reference, error} | _rest], reference, _response, _max_bytes),
    do: {:error, failure(error)}

  defp collect([_other | rest], reference, response, max_bytes),
    do: collect(rest, reference, response, max_bytes)

  defp finish(response) do
    %{
      status: response.status,
      location: response.location,
      body: IO.iodata_to_binary(response.body)
    }
  end

  defp header(headers, name) do
    Enum.find_value(headers, fn {key, value} -> if String.downcase(key) == name, do: value end)
  end

  defp declared_length(headers) do
    with value when is_binary(value) <- header(headers, "content-length"),
         {length, ""} <- Integer.parse(String.trim(value)) do
      length
    else
      _unknown -> 0
    end
  end

  defp failure(%Mint.TransportError{reason: :timeout}), do: :timeout
  defp failure(%Mint.TransportError{reason: {:tls_alert, _alert}}), do: :tls
  defp failure(%Mint.TransportError{reason: :econnrefused}), do: :refused
  defp failure(%Mint.TransportError{reason: :closed}), do: :closed
  defp failure(%Mint.TransportError{}), do: :connect_failed
  defp failure(%Mint.HTTPError{}), do: :protocol
  defp failure(_error), do: :connect_failed
end
