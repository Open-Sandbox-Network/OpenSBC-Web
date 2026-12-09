defmodule OpenSbc.Community.Domain.RecordId do
  @moduledoc false

  @largest 9_007_199_254_740_991

  @spec parse(term()) :: {:ok, pos_integer()} | {:error, :not_found}
  def parse(value) when is_integer(value) and value > 0 and value <= @largest, do: {:ok, value}

  def parse(value) when is_binary(value) and byte_size(value) <= 16 do
    case Integer.parse(value) do
      {id, ""} when id > 0 and id <= @largest ->
        if Integer.to_string(id) == value, do: {:ok, id}, else: {:error, :not_found}

      _other ->
        {:error, :not_found}
    end
  end

  def parse(_value), do: {:error, :not_found}
end
