defmodule OpenSbc.Accounts.Domain.TotpCode do
  @moduledoc false

  @period_seconds 30
  @secret_bytes 20
  @issuer "OpenSBC"

  @spec secret_bytes() :: pos_integer()
  def secret_bytes, do: @secret_bytes

  @spec secret_from_bytes(binary()) :: String.t()
  def secret_from_bytes(bytes), do: Base.encode32(bytes, padding: false)

  @spec normalize(term()) :: String.t()
  def normalize(value) when is_binary(value) and byte_size(value) <= 64,
    do: String.replace(value, ~r/\s+/u, "")

  def normalize(_value), do: ""

  @spec well_formed?(String.t()) :: boolean()
  def well_formed?(code), do: Regex.match?(~r/\A\d{6}\z/, code)

  @spec verify(String.t(), String.t(), integer(), integer() | nil) :: {:ok, integer()} | :error
  def verify(secret, code, now_unix, last_used_step) do
    with true <- well_formed?(code),
         {:ok, key} <- decode_secret(secret) do
      current = div(now_unix, @period_seconds)
      lowest_allowed = (last_used_step || -1) + 1

      Enum.find_value([current, current - 1, current + 1], :error, fn step ->
        if step >= lowest_allowed and NimbleTOTP.valid?(key, code, time: step * @period_seconds),
          do: {:ok, step}
      end)
    else
      _invalid -> :error
    end
  end

  @spec otpauth_uri(String.t(), String.t()) :: String.t()
  def otpauth_uri(username, secret) do
    label = encode_label(@issuer) <> ":" <> encode_label(username)

    query =
      URI.encode_query(
        [secret: secret, issuer: @issuer, algorithm: "SHA1", digits: 6, period: @period_seconds],
        :rfc3986
      )

    "otpauth://totp/" <> label <> "?" <> query
  end

  @spec display_secret(String.t()) :: String.t()
  def display_secret(secret) do
    secret |> String.graphemes() |> Enum.chunk_every(4) |> Enum.map_join(" ", &Enum.join/1)
  end

  defp decode_secret(secret), do: secret |> String.upcase() |> Base.decode32(padding: false)

  defp encode_label(text), do: URI.encode(text, &URI.char_unreserved?/1)
end
