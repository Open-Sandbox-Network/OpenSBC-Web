defmodule OpenSbc.Accounts.Domain.Admin.ListingLimit do
  @moduledoc false

  @default 3
  @maximum 100

  @spec default() :: pos_integer()
  def default, do: @default

  @spec maximum() :: pos_integer()
  def maximum, do: @maximum

  @spec effective(integer() | nil) :: non_neg_integer()
  def effective(limit) when is_integer(limit) and limit >= 0, do: min(limit, @maximum)
  def effective(_limit), do: @default

  @spec remaining(integer() | nil, integer()) :: non_neg_integer()
  def remaining(limit, owned), do: max(0, effective(limit) - max(0, owned))

  @spec parse(term()) ::
          {:ok, non_neg_integer() | nil} | {:error, {:invalid, [{:listing_limit, String.t()}]}}
  def parse(nil), do: {:ok, nil}

  def parse(value) when is_binary(value) do
    trimmed = String.trim(value)

    cond do
      trimmed == "" -> {:ok, nil}
      Regex.match?(~r/^\d{1,3}$/, trimmed) -> within_maximum(String.to_integer(trimmed))
      true -> invalid()
    end
  end

  def parse(_value), do: invalid()

  defp within_maximum(limit) when limit <= @maximum, do: {:ok, limit}
  defp within_maximum(_limit), do: invalid()

  defp invalid do
    {:error,
     {:invalid,
      [
        listing_limit:
          "Enter a whole number from 0 to 100, or leave the field empty for the default."
      ]}}
  end
end
