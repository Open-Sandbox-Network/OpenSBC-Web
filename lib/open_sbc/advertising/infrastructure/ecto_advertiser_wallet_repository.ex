defmodule OpenSbc.Advertising.Infrastructure.EctoAdvertiserWalletRepository do
  @moduledoc false

  @behaviour OpenSbc.Advertising.Application.WalletRepository

  import Ecto.Query

  alias OpenSbc.Advertising.Infrastructure.{
    AdCampaignRecord,
    AdvertiserWalletRecord,
    AdvertisingBillingEventRecord
  }

  alias OpenSbc.Directory.Infrastructure.SandboxRecord
  alias OpenSbc.FeatureFlags.Application.FeatureFlags
  alias OpenSbc.Repo

  @micro_per_cent 1_000
  @feature_keys %{
    "sandbox" => "advertising_sandboxes",
    "job" => "advertising_jobs",
    "update" => "advertising_updates"
  }

  @impl true
  def balance(user_id) do
    case Repo.get_by(AdvertiserWalletRecord, user_id: user_id) do
      nil ->
        %{balance_microunits: 0, total_spent_microunits: 0, milestone_credit_granted: false}

      wallet ->
        wallet
        |> Map.take([:balance_microunits, :total_spent_microunits, :milestone_credit_granted])
    end
  end

  @impl true
  def credit_topup(user_id, session_id, amount_cents) do
    amount = amount_cents * @micro_per_cent

    Repo.transaction(fn ->
      wallet = ensure_wallet(user_id)
      now = DateTime.utc_now(:second)

      case Repo.insert_all(
             AdvertisingBillingEventRecord,
             [
               %{
                 user_id: user_id,
                 kind: "stripe_topup",
                 amount_microunits: amount,
                 stripe_session_id: session_id,
                 inserted_at: now
               }
             ],
             on_conflict: :nothing
           ) do
        {1, _rows} ->
          Repo.update_all(
            from(w in AdvertiserWalletRecord, where: w.id == ^wallet.id),
            inc: [balance_microunits: amount]
          )

          :ok

        {0, _rows} ->
          :already_applied
      end
    end)
    |> case do
      {:ok, :already_applied} -> :ok
      {:ok, :ok} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  @impl true
  def record_usage(campaign_id, kind, visitor_hash, day, viewer_id, cost, milestone, reward) do
    Repo.transact(
      fn ->
        case campaign_advertiser(campaign_id) do
          nil ->
            {:error, :not_found}

          {user_id, _campaign} when user_id == viewer_id ->
            {:error, :self_interaction}

          {user_id, campaign} ->
            case billing_state(campaign.target_type) do
              :trial ->
                {:ok, :free_trial}

              state when state in [:on, :required, :payment_required] ->
                wallet = ensure_wallet(user_id)
                now = DateTime.utc_now(:second)

                case Repo.insert_all(
                       AdvertisingBillingEventRecord,
                       [
                         %{
                           user_id: user_id,
                           campaign_id: campaign.id,
                           kind: "ad_#{kind}",
                           amount_microunits: -cost,
                           visitor_hash: visitor_hash,
                           event_day: day,
                           inserted_at: now
                         }
                       ],
                       on_conflict: :nothing
                     ) do
                  {1, _rows} ->
                    {:ok, debit_wallet(wallet, campaign, cost, milestone, reward)}

                  {0, _rows} ->
                    {:error, :duplicate}
                end

              _unavailable ->
                {:error, :not_available}
            end
        end
      end,
      mode: :immediate
    )
    |> case do
      {:ok, result} -> result
      {:error, :duplicate} -> :duplicate
      {:error, :self_interaction} -> :self_interaction
      {:error, reason} -> {:error, reason}
    end
  end

  @impl true
  def prune_expired_events(cutoff) do
    {updated, _rows} =
      Repo.update_all(
        from(e in AdvertisingBillingEventRecord,
          where: not is_nil(e.visitor_hash) and e.event_day < ^cutoff
        ),
        set: [visitor_hash: nil]
      )

    updated
  end

  defp debit_wallet(wallet, campaign, cost, milestone, reward) do
    now = DateTime.utc_now(:second)

    {count, _rows} =
      Repo.update_all(
        from(w in AdvertiserWalletRecord,
          where: w.id == ^wallet.id and w.balance_microunits >= ^cost
        ),
        inc: [balance_microunits: -cost, total_spent_microunits: cost],
        set: [updated_at: now]
      )

    if count == 0 do
      Repo.rollback(:insufficient_balance)
    else
      updated_wallet = Repo.get!(AdvertiserWalletRecord, wallet.id)
      grant_milestone(updated_wallet, campaign, milestone, reward)
      :charged
    end
  end

  defp grant_milestone(wallet, campaign, milestone, reward) do
    {count, _rows} =
      Repo.update_all(
        from(w in AdvertiserWalletRecord,
          where:
            w.id == ^wallet.id and not w.milestone_credit_granted and
              w.total_spent_microunits >= ^milestone
        ),
        inc: [balance_microunits: reward],
        set: [milestone_credit_granted: true, updated_at: DateTime.utc_now(:second)]
      )

    if count == 1 do
      Repo.insert!(%AdvertisingBillingEventRecord{
        user_id: wallet.user_id,
        campaign_id: campaign.id,
        kind: "milestone_credit",
        amount_microunits: reward
      })
    end
  end

  defp campaign_advertiser(campaign_id) do
    today = Date.utc_today()

    Repo.one(
      from c in AdCampaignRecord,
        join: s in SandboxRecord,
        on: s.id == c.sandbox_id,
        left_join: j in OpenSbc.Community.Infrastructure.JobRecord,
        on: c.target_type == "job" and j.id == c.target_id and j.sandbox_id == s.id,
        left_join: u in OpenSbc.Community.Infrastructure.UpdateRecord,
        on: c.target_type == "update" and u.id == c.target_id and u.sandbox_id == s.id,
        where:
          c.id == ^campaign_id and not is_nil(c.advertiser_id) and c.active and
            not c.suspended and
            s.published and
            is_nil(s.shut_down_on) and
            ((c.target_type == "sandbox" and c.target_id == s.id) or
               (c.target_type == "job" and not is_nil(j.id) and j.status == "open" and
                  (is_nil(j.deadline) or j.deadline >= ^today)) or
               (c.target_type == "update" and not is_nil(u.id) and u.status == "published")),
        select: {c.advertiser_id, c}
    )
  end

  defp billing_state(target_type) do
    case Map.fetch(@feature_keys, target_type) do
      {:ok, key} -> FeatureFlags.state(key)
      :error -> :off
    end
  end

  defp ensure_wallet(user_id) do
    now = DateTime.utc_now(:second)

    Repo.insert_all(
      AdvertiserWalletRecord,
      [%{user_id: user_id, inserted_at: now, updated_at: now}],
      on_conflict: :nothing
    )

    Repo.get_by!(AdvertiserWalletRecord, user_id: user_id)
  end
end
