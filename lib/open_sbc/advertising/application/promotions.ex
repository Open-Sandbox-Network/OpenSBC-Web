defmodule OpenSbc.Advertising.Application.Promotions do
  @moduledoc false

  alias OpenSbc.Advertising.Application.CampaignRepository
  alias OpenSbc.Community.Application.AuthorisePosting
  alias OpenSbc.FeatureFlags.Application.FeatureFlags

  @limit 4
  @feature_keys %{
    "sandbox" => "advertising_sandboxes",
    "job" => "advertising_jobs",
    "update" => "advertising_updates"
  }

  def feature_state(target_type) do
    case Map.fetch(@feature_keys, target_type) do
      {:ok, feature_key} -> FeatureFlags.state(feature_key)
      :error -> :off
    end
  end

  def featured(target_type) do
    if feature_state(target_type) in [:trial, :on, :required] do
      CampaignRepository.impl().featured(target_type, @limit)
    else
      []
    end
  end

  def manage(slug, viewer) do
    with {:ok, sandbox} <- AuthorisePosting.call(slug, viewer) do
      all_targets = CampaignRepository.impl().targets_for_sandbox(sandbox.id)

      target_labels =
        Map.new(all_targets, fn target ->
          {{target.target_type, target.target_id}, target.label}
        end)

      campaigns = CampaignRepository.impl().list_for_sandbox(sandbox.id)

      campaigns =
        Enum.map(campaigns, fn campaign ->
          label =
            Map.get(target_labels, {campaign.target_type, campaign.target_id}, "Unavailable item")

          Map.put(campaign, :label, label)
        end)

      {:ok,
       %{
         sandbox: sandbox,
         campaigns: campaigns,
         targets:
           Enum.filter(all_targets, &(feature_state(&1.target_type) in [:trial, :on, :required])),
         states: Map.new(@feature_keys, fn {type, _key} -> {type, feature_state(type)} end)
       }}
    end
  end

  def create(slug, viewer, target_type, target_id) when is_binary(target_id) do
    with {:ok, sandbox} <- AuthorisePosting.call(slug, viewer),
         true <-
           feature_state(target_type) in [:trial, :on, :required] || {:error, :not_available},
         {:ok, id} <- positive_id(target_id),
         result <- CampaignRepository.impl().create(sandbox.id, target_type, id) do
      result
    end
  end

  def create(_slug, _viewer, _target_type, _target_id), do: {:error, :invalid_target}

  def pause(slug, viewer, campaign_id) do
    with {:ok, sandbox} <- AuthorisePosting.call(slug, viewer),
         {:ok, id} <- positive_id(campaign_id) do
      CampaignRepository.impl().pause(sandbox.id, id)
    end
  end

  defp positive_id(value) when is_integer(value) and value > 0, do: {:ok, value}

  defp positive_id(value) when is_binary(value) do
    case Integer.parse(value) do
      {id, ""} when id > 0 -> {:ok, id}
      _other -> {:error, :invalid_target}
    end
  end

  defp positive_id(_value), do: {:error, :invalid_target}
end
