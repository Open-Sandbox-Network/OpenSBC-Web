defmodule OpenSbc.Input.Domain.Text do
  @moduledoc false

  @max_web_address_bytes 2048

  @spec line(term()) :: String.t()
  def line(value) when is_binary(value) do
    value
    |> normalise()
    |> String.replace(
      ~r/[\x{200B}\x{200E}\x{200F}\x{202A}-\x{202E}\x{2060}\x{2066}-\x{2069}\x{FEFF}]/u,
      ""
    )
    |> String.replace(~r/\s+/u, " ")
    |> String.replace(~r/[\x{0000}-\x{001F}\x{007F}-\x{009F}]/u, "")
    |> String.trim()
  end

  def line(_value), do: ""

  @spec text(term()) :: String.t()
  def text(value) when is_binary(value) do
    value
    |> normalise()
    |> String.replace(["\r\n", "\r"], "\n")
    |> String.replace(~r/[\x{0000}-\x{0008}\x{000B}-\x{001F}\x{007F}-\x{009F}]/u, "")
    |> String.trim()
  end

  def text(_value), do: ""

  @spec code_points(String.t()) :: non_neg_integer()
  def code_points(value) when is_binary(value), do: value |> String.codepoints() |> length()

  @spec fetch(map(), String.t()) :: {:ok, String.t()} | :error
  def fetch(params, key) when is_map(params) do
    case Map.get(params, key, "") do
      value when is_binary(value) -> if String.valid?(value), do: {:ok, value}, else: :error
      _other -> :error
    end
  end

  @spec grouped(integer()) :: String.t()
  def grouped(number) when is_integer(number) do
    number
    |> Integer.to_string()
    |> String.reverse()
    |> String.replace(~r/(\d{3})(?=\d)/, "\\1,")
    |> String.reverse()
  end

  @spec too_long?(String.t(), non_neg_integer()) :: boolean()
  def too_long?(value, max), do: code_points(value) > max

  @spec too_long_message(non_neg_integer()) :: String.t()
  def too_long_message(max), do: "Use #{grouped(max)} characters or fewer."

  @spec web_address(term()) :: {:ok, String.t()} | :error
  def web_address(value) do
    case line(value) do
      address when byte_size(address) > @max_web_address_bytes -> :error
      address -> check_web_address(address)
    end
  end

  @spec web_address_message() :: String.t()
  def web_address_message, do: "Enter a full web address that starts with http:// or https://."

  @spec blank_to_nil(String.t()) :: String.t() | nil
  def blank_to_nil(""), do: nil
  def blank_to_nil(text), do: text

  defp normalise(value), do: value |> String.replace_invalid("") |> String.normalize(:nfc)

  defp check_web_address(address) do
    case URI.new(address) do
      {:ok, %URI{scheme: scheme, host: host}}
      when scheme in ["http", "https"] and is_binary(host) and host != "" ->
        {:ok, address}

      _other ->
        :error
    end
  end
end
