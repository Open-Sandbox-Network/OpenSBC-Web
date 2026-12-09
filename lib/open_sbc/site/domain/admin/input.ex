defmodule OpenSbc.Site.Domain.Admin.Input do
  @moduledoc false

  @spec id(term()) :: {:ok, pos_integer()} | {:error, :not_found}
  def id(value) when is_integer(value) and value > 0, do: {:ok, value}

  def id(value) when is_binary(value) and byte_size(value) in 1..16 do
    case Integer.parse(value) do
      {number, ""} when number > 0 -> {:ok, number}
      _other -> {:error, :not_found}
    end
  end

  def id(_value), do: {:error, :not_found}

  @spec choice(term(), [String.t()], String.t()) :: String.t()
  def choice(value, allowed, default) do
    if is_binary(value) and value in allowed, do: value, else: default
  end

  @spec flag(term()) :: boolean()
  def flag(value), do: value in [true, "true"]
end
