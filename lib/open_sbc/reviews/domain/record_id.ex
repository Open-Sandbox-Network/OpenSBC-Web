defmodule OpenSbc.Reviews.Domain.RecordId do
  @moduledoc false

  @max_id 9_007_199_254_740_991

  @spec parse(term()) :: {:ok, pos_integer()} | {:error, :not_found}
  def parse(value) when is_integer(value) and value > 0 and value <= @max_id, do: {:ok, value}

  def parse(value) when is_binary(value) and byte_size(value) <= 16 do
    case Integer.parse(value) do
      {id, ""} when id > 0 and id <= @max_id -> {:ok, id}
      _ -> {:error, :not_found}
    end
  end

  def parse(_value), do: {:error, :not_found}
end
