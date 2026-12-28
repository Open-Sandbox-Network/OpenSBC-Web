defmodule OpenSbc.Advertising.AdvertiserWalletTest do
  use OpenSbc.DataCase, async: false

  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Advertising.Application.{AdvertiserWallet, StripeCheckout}
  alias OpenSbc.Advertising.Infrastructure.{AdCampaignRecord, AdvertiserWalletRecord}
  alias OpenSbc.Directory.Infrastructure.{OwnerRecord, SandboxRecord}

  test "a Stripe top-up is idempotent and $50 of ad usage grants one $50 credit" do
    advertiser = Repo.insert!(%UserRecord{username: "wallet-advertiser", password_hash: "test"})
    sandbox = Repo.insert!(%SandboxRecord{name: "Wallet sandbox", slug: "wallet-sandbox"})

    Repo.insert!(%OwnerRecord{
      sandbox_id: sandbox.id,
      user_id: advertiser.id,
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
end
