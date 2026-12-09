defmodule OpenSbc.Verification.Domain.Proof do
  @moduledoc false

  alias OpenSbc.Verification.Domain.Token

  @record_prefix "opensbc-verify="
  @record_prefix_size byte_size(@record_prefix)
  @manifest_path "/.well-known/opensbc.json"
  @manifest_value_max 200
  @redirect_path_max 2048

  @type dns_failure :: :no_record | :record_mismatch
  @type manifest_failure :: :invalid_manifest | :missing_value | :value_mismatch

  @spec record_value(String.t()) :: String.t()
  def record_value(token), do: @record_prefix <> token

  @spec record_prefix() :: String.t()
  def record_prefix, do: @record_prefix

  @spec manifest_path() :: String.t()
  def manifest_path, do: @manifest_path

  @spec manifest_url(String.t()) :: String.t()
  def manifest_url(host), do: "https://" <> host <> @manifest_path

  @spec manifest_body(String.t()) :: String.t()
  def manifest_body(token), do: ~s({"verification": "#{token}"})

  @spec dns_outcome([binary()], String.t()) :: :ok | {:error, dns_failure()}
  def dns_outcome(records, token) do
    candidates =
      records
      |> Enum.filter(&String.valid?/1)
      |> Enum.map(&String.trim/1)
      |> Enum.flat_map(&record_candidate/1)

    cond do
      candidates == [] -> {:error, :no_record}
      Enum.any?(candidates, &Token.matches?(&1, token)) -> :ok
      true -> {:error, :record_mismatch}
    end
  end

  @spec manifest_outcome(binary(), String.t()) :: :ok | {:error, manifest_failure()}
  def manifest_outcome(body, token) do
    with {:ok, document} <- decode(strip_byte_order_mark(body)),
         {:ok, value} <- verification_value(document) do
      if Token.matches?(value, token), do: :ok, else: {:error, :value_mismatch}
    end
  end

  @spec redirect_path(String.t() | nil, String.t()) :: {:ok, String.t()} | :error
  def redirect_path(location, host) when is_binary(location) do
    with {:ok, reference} <- URI.new(location),
         %URI{scheme: "https", host: target_host, port: 443} = target <-
           URI.merge(URI.parse(manifest_url(host)), reference),
         true <- normalise_host(target_host) == host,
         path = path_with_query(target),
         true <- byte_size(path) <= @redirect_path_max do
      {:ok, path}
    else
      _elsewhere -> :error
    end
  end

  def redirect_path(_location, _host), do: :error

  defp record_candidate(<<prefix::binary-size(@record_prefix_size), rest::binary>>) do
    if String.downcase(prefix) == @record_prefix, do: [rest], else: []
  end

  defp record_candidate(_value), do: []

  defp strip_byte_order_mark(<<0xEF, 0xBB, 0xBF, rest::binary>>), do: rest
  defp strip_byte_order_mark(body), do: body

  defp decode(body) do
    with true <- String.valid?(body),
         {:ok, %{} = document} <- JSON.decode(body) do
      {:ok, document}
    else
      _invalid -> {:error, :invalid_manifest}
    end
  end

  defp verification_value(%{"verification" => value}) when is_binary(value) do
    if String.length(value) <= @manifest_value_max,
      do: {:ok, value},
      else: {:error, :value_mismatch}
  end

  defp verification_value(_document), do: {:error, :missing_value}

  defp normalise_host(nil), do: nil
  defp normalise_host(host), do: host |> String.downcase() |> String.replace_suffix(".", "")

  defp path_with_query(%URI{path: path, query: nil}), do: path || "/"
  defp path_with_query(%URI{path: path, query: query}), do: (path || "/") <> "?" <> query
end
