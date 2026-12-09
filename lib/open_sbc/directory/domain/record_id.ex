defmodule OpenSbc.Directory.Domain.RecordId do
  @moduledoc false

  @largest 9_007_199_254_740_991

  @spec parse(term()) :: {:ok, pos_integer()} | {:error, :not_found}
  def parse(value) when is_integer(value) and value > 0 and value <= @largest, do: {:ok, value}

  def parse(value) when is_binary(value) and byte_size(value) in 1..16 do
    if String.match?(value, ~r/^[0-9]+$/) do
      value |> String.to_integer() |> parse()
    else
      {:error, :not_found}
    end
  end

  def parse(_value), do: {:error, :not_found}
end
