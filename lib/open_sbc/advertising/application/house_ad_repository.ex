defmodule OpenSbc.Advertising.Application.HouseAdRepository do
  @moduledoc false

  @callback featured(String.t(), pos_integer()) :: [map()]
  @callback list() :: [map()]
  @callback create(map()) :: :ok | {:error, term()}
  @callback update(pos_integer(), map()) :: :ok | {:error, term()}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
