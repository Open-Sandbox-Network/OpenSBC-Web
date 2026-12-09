defmodule OpenSbc.Accounts.Domain.RecoveryCode do
  @moduledoc false

  @alphabet "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
  @codes_per_set 10
  @characters_per_code 10

  @spec random_bytes_needed() :: pos_integer()
  def random_bytes_needed, do: @codes_per_set * @characters_per_code

  @spec set_from_bytes(binary()) :: [String.t()]
  def set_from_bytes(bytes) when byte_size(bytes) == @codes_per_set * @characters_per_code do
    for <<chunk::binary-size(@characters_per_code) <- bytes>>, do: code_from_bytes(chunk)
  end

  @spec digest(String.t()) :: String.t()
  def digest(code), do: :crypto.hash(:sha256, normalize(code)) |> Base.encode16(case: :lower)

  defp normalize(code), do: code |> String.upcase() |> String.replace(~r/[^A-Z0-9]/, "")

  defp code_from_bytes(chunk) do
    characters =
      for <<byte <- chunk>>,
        into: "",
        do: <<:binary.at(@alphabet, rem(byte, byte_size(@alphabet)))>>

    binary_part(characters, 0, 5) <> "-" <> binary_part(characters, 5, 5)
  end
end
