defmodule OpenSbc.Search.Domain.Folding do
  @moduledoc false

  @spec fold(String.t()) :: String.t()
  def fold(text) when is_binary(text) do
    text
    |> String.normalize(:nfkd)
    |> String.replace(~r/\p{Mn}/u, "")
    |> String.downcase()
  end

  @spec contains?(String.t() | nil, String.t()) :: boolean()
  def contains?(nil, _needle), do: false
  def contains?(haystack, needle), do: String.contains?(fold(haystack), fold(needle))
end
