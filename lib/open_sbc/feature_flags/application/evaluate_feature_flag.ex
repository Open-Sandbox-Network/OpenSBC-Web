defmodule OpenSbc.FeatureFlags.Application.EvaluateFeatureFlag do
  @moduledoc false

  alias OpenSbc.FeatureFlags.Application.FeatureFlagRepository
  alias OpenSbc.FeatureFlags.Domain.FeatureFlag

  def call(key, now \\ DateTime.utc_now() |> DateTime.truncate(:second))

  def call(key, %DateTime{} = now) when is_binary(key) do
    case FeatureFlagRepository.impl().fetch(key) do
      {:ok, attributes} -> FeatureFlag.evaluate(attributes, now)
      {:error, :not_found} -> FeatureFlag.disabled(key)
    end
  end
end
