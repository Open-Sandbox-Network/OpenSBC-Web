defmodule OpenSbc.FeatureFlags.Application.FeatureFlags do
  @moduledoc false

  alias OpenSbc.FeatureFlags.Application.EvaluateFeatureFlag

  def evaluate(key, now \\ DateTime.utc_now() |> DateTime.truncate(:second)),
    do: EvaluateFeatureFlag.call(key, now)

  def state(key, now \\ DateTime.utc_now() |> DateTime.truncate(:second)),
    do: evaluate(key, now).state

  def enabled?(key, now \\ DateTime.utc_now() |> DateTime.truncate(:second)),
    do: state(key, now) in [:trial, :on, :required]
end
