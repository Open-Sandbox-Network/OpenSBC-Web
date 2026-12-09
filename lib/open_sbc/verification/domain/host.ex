defmodule OpenSbc.Verification.Domain.Host do
  @moduledoc false

  @max_length 253
  @reserved_top_level ~w(alt arpa corp example home internal intranet invalid lan local localdomain localhost onion private test)
  @label ~r/^(?!-)[a-z0-9-]{1,63}(?<!-)$/
  @top_level ~r/^(?:[a-z]{2,63}|xn--[a-z0-9-]{1,59})$/

  @spec from_website_url(String.t() | nil) :: {:ok, String.t()} | :error
  def from_website_url(url) when is_binary(url) do
    case URI.new(url) do
      {:ok, %URI{scheme: scheme, host: host}}
      when scheme in ["http", "https"] and is_binary(host) and host != "" ->
        {:ok, host |> String.downcase() |> String.replace_suffix(".", "")}

      _invalid ->
        :error
    end
  end

  def from_website_url(_url), do: :error

  @spec verifies?(String.t() | nil, String.t() | nil) :: boolean()
  def verifies?(_website_url, nil), do: false
  def verifies?(website_url, domain), do: from_website_url(website_url) == {:ok, domain}

  @spec public_name?(String.t()) :: boolean()
  def public_name?(host) when is_binary(host) do
    labels = String.split(host, ".")

    byte_size(host) <= @max_length and host == String.downcase(host) and
      not ip_literal?(host) and length(labels) >= 2 and
      Enum.all?(labels, &Regex.match?(@label, &1)) and public_top_level?(List.last(labels))
  end

  defp public_top_level?(label),
    do: Regex.match?(@top_level, label) and label not in @reserved_top_level

  defp ip_literal?(host) do
    candidate = host |> String.trim_leading("[") |> String.trim_trailing("]")
    match?({:ok, _address}, :inet.parse_address(String.to_charlist(candidate)))
  end
end
