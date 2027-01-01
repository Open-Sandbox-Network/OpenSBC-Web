defmodule OpenSbc.FeatureFlags.Application.ManageFeatureFlags do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.FeatureFlags.Application.FeatureFlagRepository
  alias OpenSbc.FeatureFlags.Domain.{FeatureFlag, FeatureFlagSettings}

  def list(viewer) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      {:ok, FeatureFlagRepository.impl().list()}
    end
  end

  def create(viewer, params) when is_map(params) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, attrs} <- FeatureFlagSettings.parse(params["key"], params),
         :ok <- FeatureFlagRepository.impl().create(attrs) do
      :ok
    end
  end

  def update(viewer, key, params) when is_map(params) do
    repository = FeatureFlagRepository.impl()

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, attrs} <- FeatureFlagSettings.parse(key, params),
         {:ok, current} <- repository.fetch(key),
         :ok <- protect_required_schedule(current, attrs),
         :ok <- repository.update(key, Map.delete(attrs, :key)) do
      :ok
    end
  end

  defp protect_required_schedule(current, attrs) do
    state = FeatureFlag.evaluate(current, DateTime.utc_now(:second)).state

    locked_fields_changed? =
      state == :required and
        (attrs.starts_at != current.starts_at or attrs.required_at != current.required_at)

    if locked_fields_changed?,
      do:
        {:error,
         {:invalid,
          [
            required_at:
              "A mandatory feature's start and required dates cannot be changed after enforcement begins."
          ]}},
      else: :ok
  end
end
