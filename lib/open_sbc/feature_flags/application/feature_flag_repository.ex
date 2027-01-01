defmodule OpenSbc.FeatureFlags.Application.FeatureFlagRepository do
  @moduledoc false

  @callback fetch(String.t()) :: {:ok, map()} | {:error, :not_found}
  @callback list() :: [map()]
  @callback create(map()) :: :ok | {:error, :exists}
  @callback update(String.t(), map()) :: :ok | {:error, :not_found | term()}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
