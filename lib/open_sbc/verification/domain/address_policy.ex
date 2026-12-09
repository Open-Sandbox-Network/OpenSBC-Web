defmodule OpenSbc.Verification.Domain.AddressPolicy do
  @moduledoc false

  import Bitwise

  @blocked_ipv4 [
    {{0, 0, 0, 0}, 8},
    {{10, 0, 0, 0}, 8},
    {{100, 64, 0, 0}, 10},
    {{127, 0, 0, 0}, 8},
    {{169, 254, 0, 0}, 16},
    {{172, 16, 0, 0}, 12},
    {{192, 0, 0, 0}, 24},
    {{192, 0, 2, 0}, 24},
    {{192, 88, 99, 0}, 24},
    {{192, 168, 0, 0}, 16},
    {{198, 18, 0, 0}, 15},
    {{198, 51, 100, 0}, 24},
    {{203, 0, 113, 0}, 24},
    {{224, 0, 0, 0}, 4},
    {{240, 0, 0, 0}, 4}
  ]

  @global_unicast_ipv6 {{0x2000, 0, 0, 0, 0, 0, 0, 0}, 3}

  @blocked_ipv6 [
    {{0x2001, 0, 0, 0, 0, 0, 0, 0}, 23},
    {{0x2001, 0x0DB8, 0, 0, 0, 0, 0, 0}, 32},
    {{0x2002, 0, 0, 0, 0, 0, 0, 0}, 16},
    {{0x3FFF, 0, 0, 0, 0, 0, 0, 0}, 20}
  ]

  @spec public?(:inet.ip_address()) :: boolean()
  def public?({_, _, _, _} = address) do
    not Enum.any?(@blocked_ipv4, &within?(address, &1, 32))
  end

  def public?({0, 0, 0, 0, 0, 0xFFFF, high, low}), do: public?(embedded_ipv4(high, low))
  def public?({0x64, 0xFF9B, 0, 0, 0, 0, high, low}), do: public?(embedded_ipv4(high, low))

  def public?({_, _, _, _, _, _, _, _} = address) do
    within?(address, @global_unicast_ipv6, 128) and
      not Enum.any?(@blocked_ipv6, &within?(address, &1, 128))
  end

  def public?(_address), do: false

  @spec preferred([:inet.ip_address()]) :: :inet.ip_address() | nil
  def preferred(addresses) do
    Enum.find(addresses, &(tuple_size(&1) == 4)) || List.first(addresses)
  end

  defp within?(address, {network, prefix_bits}, width) do
    shift = width - prefix_bits
    to_integer(address) >>> shift == to_integer(network) >>> shift
  end

  defp embedded_ipv4(high, low), do: {high >>> 8, high &&& 0xFF, low >>> 8, low &&& 0xFF}

  defp to_integer({_, _, _, _} = address), do: pack(address, 8)
  defp to_integer({_, _, _, _, _, _, _, _} = address), do: pack(address, 16)

  defp pack(address, bits_per_part) do
    address
    |> Tuple.to_list()
    |> Enum.reduce(0, fn part, packed -> packed <<< bits_per_part ||| part end)
  end
end
