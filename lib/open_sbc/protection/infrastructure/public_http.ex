defmodule OpenSbc.Protection.Infrastructure.PublicHttp do
  @moduledoc false

  alias OpenSbc.Verification.Domain.{AddressPolicy, Host}

  @max_header_bytes 32_768

  @type target :: %{
          scheme: :http | :https,
          host: String.t(),
          port: :inet.port_number(),
          path: String.t()
        }
  @type failure ::
          :invalid_address
          | :private_address
          | :dns
          | :timeout
          | :tls
          | :refused
          | :closed
          | :connect_failed
          | :protocol

  @spec open(String.t(), integer()) :: {:ok, Mint.HTTP.t(), target()} | {:error, failure()}
  def open(url, deadline) do
    with {:ok, target} <- target(url),
         {:ok, address} <- resolve(target.host, deadline),
         {:ok, conn} <- connect(target, address, deadline) do
      {:ok, conn, target}
    end
  end

  @spec target(String.t()) :: {:ok, target()} | {:error, :invalid_address}
  def target(url) do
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

  @spec remaining(integer()) :: non_neg_integer()
  def remaining(deadline), do: max(deadline - System.monotonic_time(:millisecond), 0)

  @spec failure(term()) :: failure()
  def failure(%Mint.TransportError{reason: :timeout}), do: :timeout
  def failure(%Mint.TransportError{reason: {:tls_alert, _alert}}), do: :tls
  def failure(%Mint.TransportError{reason: :econnrefused}), do: :refused
  def failure(%Mint.TransportError{reason: :closed}), do: :closed
  def failure(%Mint.TransportError{}), do: :connect_failed
  def failure(%Mint.HTTPError{}), do: :protocol
  def failure(_error), do: :connect_failed

  defp request_path(path, query) do
    base = if path in [nil, ""], do: "/", else: path
    if query in [nil, ""], do: base, else: base <> "?" <> query
  end

  defp resolve(host, deadline) do
    case addresses(host, remaining(deadline)) do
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
    |> Task.yield_many(timeout_ms)
    |> Enum.flat_map(fn
      {_task, {:ok, {:ok, found}}} ->
        found

      {task, _no_answer} ->
        Task.shutdown(task, :brutal_kill)
        []
    end)
  end

  defp connect(target, address, deadline) do
    timeout = remaining(deadline)

    transport_options =
      if tuple_size(address) == 8,
        do: [timeout: timeout, inet6: true, inet4: false],
        else: [timeout: timeout]

    case Mint.HTTP.connect(target.scheme, address, target.port,
           hostname: target.host,
           mode: :passive,
           protocols: [:http1],
           max_header_list_size: @max_header_bytes,
           transport_opts: transport_options
         ) do
      {:ok, conn} -> {:ok, conn}
      {:error, error} -> {:error, failure(error)}
    end
  end
end
