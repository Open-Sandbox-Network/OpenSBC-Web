defmodule OpenSbc.Advertising.Application.Promotions do
  @moduledoc false

  alias OpenSbc.Advertising.Application.CampaignRepository
  alias OpenSbc.Advertising.Application.{AdvertiserWallet, StripeCheckout}
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.AuthorisePosting
  alias OpenSbc.Community.Domain.RecordId
  alias OpenSbc.FeatureFlags.Application.FeatureFlags

  @limit 4
  @minimum_paid_balance 10_000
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
    state = feature_state(target_type)

    cond do
      StripeCheckout.available?() and state in [:trial, :on, :required, :payment_required] ->
        CampaignRepository.impl().featured(target_type, @limit, minimum_balance(state))

      not StripeCheckout.billing_enabled?() and state in [:trial, :on, :required] ->
        CampaignRepository.impl().featured(target_type, @limit, nil)

      true ->
        []
    end
  end

  def featured_sandboxes do
    state = feature_state("sandbox")

    cond do
      StripeCheckout.available?() and state in [:trial, :on, :required, :payment_required] ->
        CampaignRepository.impl().featured_sandboxes(@limit, minimum_balance(state))

      not StripeCheckout.billing_enabled?() and state in [:trial, :on, :required] ->
        CampaignRepository.impl().featured_sandboxes(@limit, nil)

      true ->
        []
    end
  end

  def destination(campaign_id), do: CampaignRepository.impl().destination(campaign_id)

  def record_view(campaign_id, visitor_hash, day, viewer_id) do
    if StripeCheckout.available?() do
      AdvertiserWallet.record_view(campaign_id, visitor_hash, day, viewer_id)
    else
      :duplicate
    end
  end

  def record_click(campaign_id, visitor_hash, day, viewer_id) do
    if StripeCheckout.available?() do
      AdvertiserWallet.record_click(campaign_id, visitor_hash, day, viewer_id)
    else
      :duplicate
    end
  end

  def manage(slug, viewer) do
    case AuthorisePosting.call(slug, viewer) do
      {:ok, sandbox} ->
        manage_authorized(sandbox, viewer)

      {:error, :forbidden} when is_struct(viewer, Viewer) ->
        manage_as_advertiser(slug, viewer)

      error ->
        error
    end
  end

  def create(slug, viewer, target_type, target_id) when is_binary(target_id) do
    with {:ok, sandbox} <- AuthorisePosting.call(slug, viewer),
         :ok <- eligible_to_create(target_type, viewer.id),
         {:ok, id} <- positive_id(target_id) do
      CampaignRepository.impl().create(sandbox.id, viewer.id, target_type, id)
    end
  end

  def create(_slug, _viewer, _target_type, _target_id), do: {:error, :invalid_target}

  def pause(slug, %Viewer{id: advertiser_id} = viewer, campaign_id) do
    with {:ok, id} <- positive_id(campaign_id) do
      case CampaignRepository.impl().pause_for_advertiser(advertiser_id, id) do
        :ok ->
          :ok

        {:error, :not_found} ->
          with {:ok, sandbox} <- AuthorisePosting.call(slug, viewer) do
            CampaignRepository.impl().pause(sandbox.id, id)
          end
      end
    end
  end

  def pause(_slug, _viewer, _campaign_id), do: {:error, :forbidden}

  defp manage_authorized(sandbox, viewer) do
    all_targets = CampaignRepository.impl().targets_for_sandbox(sandbox.id)
    states = feature_states()

    target_labels =
      Map.new(all_targets, fn target ->
        {{target.target_type, target.target_id}, target.label}
      end)

    campaigns =
      sandbox.id
      |> CampaignRepository.impl().list_for_sandbox()
      |> Enum.map(fn campaign ->
        label =
          Map.get(target_labels, {campaign.target_type, campaign.target_id}, "Unavailable item")

        Map.put(campaign, :label, label)
      end)

    billing_enabled? = StripeCheckout.billing_enabled?()
    billing_available? = StripeCheckout.available?()

    balance_available? =
      billing_available? and
        AdvertiserWallet.balance(viewer.id).balance_microunits >= @minimum_paid_balance

    targets =
      Enum.filter(all_targets, fn target ->
        state = states[target.target_type]

        cond do
          not billing_enabled? -> state in [:trial, :on, :required]
          not billing_available? -> false
          state == :trial -> true
          state in [:on, :required, :payment_required] -> balance_available?
          true -> false
        end
      end)

    {:ok, %{sandbox: sandbox, campaigns: campaigns, targets: targets, states: states}}
  end

  defp manage_as_advertiser(slug, viewer) do
    with {:ok, sandbox, campaigns} <-
           CampaignRepository.impl().list_for_advertiser(slug, viewer.id),
         true <- campaigns != [] || {:error, :forbidden} do
      {:ok,
       %{
         sandbox: sandbox,
         campaigns: Enum.map(campaigns, &Map.put(&1, :label, &1.label || "Unavailable item")),
         targets: [],
         states: feature_states()
       }}
    end
  end

  defp positive_id(value) do
    case RecordId.parse(value) do
      {:ok, id} -> {:ok, id}
      {:error, :not_found} -> {:error, :invalid_target}
    end
  end

  defp eligible_to_create(target_type, user_id) do
    state = feature_state(target_type)

    cond do
      StripeCheckout.billing_enabled?() and StripeCheckout.available?() and
        state in [:trial, :on, :required, :payment_required] and
          (state == :trial or
             AdvertiserWallet.balance(user_id).balance_microunits >= @minimum_paid_balance) ->
        :ok

      not StripeCheckout.billing_enabled?() and state in [:trial, :on, :required] ->
        :ok

      true ->
        {:error, :not_available}
    end
  end

  defp minimum_balance(:trial), do: nil
  defp minimum_balance(_paid_state), do: @minimum_paid_balance

  defp feature_states,
    do: Map.new(@feature_keys, fn {type, key} -> {type, FeatureFlags.state(key)} end)
end
