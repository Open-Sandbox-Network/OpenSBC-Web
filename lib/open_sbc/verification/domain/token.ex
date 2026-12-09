defmodule OpenSbc.Verification.Domain.Token do
  @moduledoc false

  @format ~r/^[0-9a-f]{32}$/

  @spec matches?(term(), String.t()) :: boolean()
  def matches?(candidate, token) when is_binary(candidate) and is_binary(token) do
    normalised = candidate |> String.trim() |> String.downcase()

    Regex.match?(@format, token) and byte_size(normalised) == byte_size(token) and
      :crypto.hash_equals(normalised, token)
  end

  def matches?(_candidate, _token), do: false
end
