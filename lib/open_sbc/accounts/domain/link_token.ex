defmodule OpenSbc.Accounts.Domain.LinkToken do
  @moduledoc false

  @random_bytes 32

  @spec random_bytes_needed() :: pos_integer()
  def random_bytes_needed, do: @random_bytes

  @spec from_bytes(binary()) :: String.t()
  def from_bytes(bytes) when byte_size(bytes) == @random_bytes,
    do: Base.url_encode64(bytes, padding: false)

  @spec well_formed?(term()) :: boolean()
  def well_formed?(token) when is_binary(token) and byte_size(token) == 43,
    do: Regex.match?(~r/\A[A-Za-z0-9_-]+\z/, token)

  def well_formed?(_token), do: false

  @spec digest(String.t()) :: String.t()
  def digest(token), do: :crypto.hash(:sha256, token) |> Base.encode16(case: :lower)
end
