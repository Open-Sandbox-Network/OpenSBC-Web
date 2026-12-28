defmodule OpenSbc.Advertising.AdvertiserWalletTest do
  use OpenSbc.DataCase, async: false

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Advertising.Application.{AdvertiserWallet, StripeCheckout}
  alias OpenSbc.Advertising.Infrastructure.{AdCampaignRecord, AdvertiserWalletRecord}
  alias OpenSbc.Community.Infrastructure.JobRecord
  alias OpenSbc.Directory.Infrastructure.{OwnerRecord, SandboxRecord}
  alias OpenSbc.FeatureFlags.Infrastructure.FeatureFlagRecord

  test "a Stripe top-up is idempotent and $50 of ad usage grants one $50 credit" do
    set_feature("advertising_sandboxes", enabled: true, starts_at: nil, trial_until: nil)

    advertiser = Repo.insert!(%UserRecord{username: "wallet-advertiser", password_hash: "test"})
    sandbox = Repo.insert!(%SandboxRecord{name: "Wallet sandbox", slug: "wallet-sandbox"})

    Repo.insert!(%OwnerRecord{
      sandbox_id: sandbox.id,
      user_id: advertiser.id,
      assigned_at: DateTime.utc_now(:second),
      active: true
    })

    campaign =
      Repo.insert!(%AdCampaignRecord{
        sandbox_id: sandbox.id,
        advertiser_id: advertiser.id,
        target_type: "sandbox",
        target_id: sandbox.id,
        active: true
      })

    assert :ok = AdvertiserWallet.credit_topup(advertiser.id, "cs_test_wallet", 5_000)
    assert :ok = AdvertiserWallet.credit_topup(advertiser.id, "cs_test_wallet", 5_000)

    wallet = Repo.get_by!(AdvertiserWalletRecord, user_id: advertiser.id)
    assert wallet.balance_microunits == 5_000_000

    day = Date.utc_today()
    assert :charged = AdvertiserWallet.record_view(campaign.id, "visitor-view", day, nil)
    assert :duplicate = AdvertiserWallet.record_view(campaign.id, "visitor-view", day, nil)

    assert :self_interaction =
             AdvertiserWallet.record_click(campaign.id, "owner-view", day, advertiser.id)

    wallet = Repo.get_by!(AdvertiserWalletRecord, user_id: advertiser.id)
    assert wallet.balance_microunits == 4_999_900
    assert wallet.total_spent_microunits == 100

    wallet
    |> Ecto.Changeset.change(
      balance_microunits: 10_000,
      total_spent_microunits: 4_990_000
    )
    |> Repo.update!()

    assert :charged = AdvertiserWallet.record_click(campaign.id, "visitor-a", day, nil)
    assert :duplicate = AdvertiserWallet.record_click(campaign.id, "visitor-a", day, nil)

    wallet = Repo.get_by!(AdvertiserWalletRecord, user_id: advertiser.id)
    assert wallet.balance_microunits == 5_000_000
    assert wallet.total_spent_microunits == 5_000_000
    assert wallet.milestone_credit_granted
  end

  test "advertising views are free and do not require a wallet during the trial" do
    set_feature(
      "advertising_sandboxes",
      enabled: true,
      starts_at: nil,
      trial_until: DateTime.add(DateTime.utc_now(:second), 1, :day)
    )

    advertiser = Repo.insert!(%UserRecord{username: "trial-advertiser", password_hash: "test"})
    sandbox = Repo.insert!(%SandboxRecord{name: "Trial sandbox", slug: "trial-sandbox"})

    campaign =
      Repo.insert!(%AdCampaignRecord{
        sandbox_id: sandbox.id,
        advertiser_id: advertiser.id,
        target_type: "sandbox",
        target_id: sandbox.id,
        active: true
      })

    assert :free_trial =
             AdvertiserWallet.record_view(campaign.id, "trial-visitor", Date.utc_today(), nil)

    assert Repo.get_by(AdvertiserWalletRecord, user_id: advertiser.id) == nil
  end

  test "closed targets and disabled ad features cannot accrue charges" do
    set_feature("advertising_jobs", enabled: true, starts_at: nil, trial_until: nil)

    advertiser = Repo.insert!(%UserRecord{username: "job-advertiser", password_hash: "test"})
    sandbox = Repo.insert!(%SandboxRecord{name: "Job sandbox", slug: "job-sandbox"})

    job =
      Repo.insert!(%JobRecord{
        sandbox_id: sandbox.id,
        author_id: advertiser.id,
        position_type: "moderator",
        title: "Moderator",
        description: "Help",
        requirements: "Experience",
        application_method: ""
      })

    campaign =
      Repo.insert!(%AdCampaignRecord{
        sandbox_id: sandbox.id,
        advertiser_id: advertiser.id,
        target_type: "job",
        target_id: job.id,
        active: true
      })

    :ok = AdvertiserWallet.credit_topup(advertiser.id, "cs_test_job", 500)
    wallet_before = AdvertiserWallet.balance(advertiser.id).balance_microunits

    job |> Ecto.Changeset.change(status: "closed") |> Repo.update!()

    assert {:error, :not_found} =
             AdvertiserWallet.record_click(
               campaign.id,
               "closed-job-visitor",
               Date.utc_today(),
               nil
             )

    job |> Ecto.Changeset.change(status: "open") |> Repo.update!()
    set_feature("advertising_jobs", enabled: false, starts_at: nil, trial_until: nil)

    assert {:error, :not_available} =
             AdvertiserWallet.record_click(
               campaign.id,
               "disabled-job-visitor",
               Date.utc_today(),
               nil
             )

    assert AdvertiserWallet.balance(advertiser.id).balance_microunits == wallet_before
  end

  test "Stripe webhooks must be signed and credit a Checkout session only once" do
    advertiser = Repo.insert!(%UserRecord{username: "stripe-advertiser", password_hash: "test"})
    secret = "whsec_local_test"
    previous = Application.get_env(:open_sbc, :stripe)
    Application.put_env(:open_sbc, :stripe, secret_key: "sk_test_local", webhook_secret: secret)

    on_exit(fn ->
      if previous,
        do: Application.put_env(:open_sbc, :stripe, previous),
        else: Application.delete_env(:open_sbc, :stripe)
    end)

    payload =
      Jason.encode!(%{
        type: "checkout.session.completed",
        data: %{
          object: %{
            id: "cs_test_webhook",
            mode: "payment",
            payment_status: "paid",
            currency: "usd",
            client_reference_id: Integer.to_string(advertiser.id),
            amount_total: 5_000,
            metadata: %{
              user_id: Integer.to_string(advertiser.id),
              amount_cents: "5000"
            }
          }
        }
      })

    timestamp = System.system_time(:second)

    digest =
      :crypto.mac(:hmac, :sha256, secret, "#{timestamp}.#{payload}")
      |> Base.encode16(case: :lower)

    signature = "t=#{timestamp},v1=#{digest}"

    assert :ok = StripeCheckout.handle_webhook(payload, signature)
    assert :ok = StripeCheckout.handle_webhook(payload, signature)

    wallet = AdvertiserWallet.balance(advertiser.id)
    assert wallet.balance_microunits == 5_000_000
  end

  defp set_feature(key, attrs) do
    Repo.get!(FeatureFlagRecord, key)
    |> Ecto.Changeset.change(attrs)
    |> Repo.update!()
  end
end
