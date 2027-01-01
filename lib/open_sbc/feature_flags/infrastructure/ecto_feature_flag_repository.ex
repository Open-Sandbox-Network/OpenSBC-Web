defmodule OpenSbc.FeatureFlags.Infrastructure.EctoFeatureFlagRepository do
  @moduledoc false

  @behaviour OpenSbc.FeatureFlags.Application.FeatureFlagRepository

  alias OpenSbc.FeatureFlags.Infrastructure.FeatureFlagRecord
  alias OpenSbc.Repo

  @impl true
  def fetch(key) do
    case Repo.get(FeatureFlagRecord, key) do
      nil ->
        {:error, :not_found}

      record ->
        {:ok,
         %{
           key: record.key,
           enabled: record.enabled,
           starts_at: record.starts_at,
           ends_at: record.ends_at,
           trial_until: record.trial_until,
           required_at: record.required_at
         }}
    end
  end

  @impl true
  def list do
    Repo.all(FeatureFlagRecord)
    |> Enum.map(&attributes/1)
  end

  @impl true
  def create(attrs) do
    case Repo.insert(FeatureFlagRecord.changeset(%FeatureFlagRecord{}, attrs)) do
      {:ok, _record} -> :ok
      {:error, _changeset} -> {:error, :exists}
    end
  end

  @impl true
  def update(key, attrs) do
    case Repo.get(FeatureFlagRecord, key) do
      nil ->
        {:error, :not_found}

      record ->
        case Repo.update(FeatureFlagRecord.changeset(record, attrs)) do
          {:ok, _record} -> :ok
          {:error, changeset} -> {:error, changeset}
        end
    end
  end

  defp attributes(record) do
    %{
      key: record.key,
      enabled: record.enabled,
      starts_at: record.starts_at,
      ends_at: record.ends_at,
      trial_until: record.trial_until,
      required_at: record.required_at
    }
  end
end
