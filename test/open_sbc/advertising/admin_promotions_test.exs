defmodule OpenSbc.Advertising.AdminPromotionsTest do
  use OpenSbc.DataCase, async: false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Accounts.Infrastructure.UserRecord
  alias OpenSbc.Advertising.Application.{ManagePromotions, Promotions}

  alias OpenSbc.Advertising.Infrastructure.{
    AdCampaignRecord,
    AdvertiserWalletRecord,
    EctoCampaignRepository,
    HouseAdRecord
  }

  alias OpenSbc.Community.Infrastructure.{JobRecord, UpdateRecord}
  alias OpenSbc.Directory.Infrastructure.{OwnerRecord, SandboxRecord}
  alias OpenSbc.FeatureFlags.Infrastructure.FeatureFlagRecord

  @admin %Viewer{id: 1, username: "admin", role: :admin}
  @user %Viewer{id: 2, username: "user", role: :user}
  @agent %Viewer{id: 3, username: "agent", role: :support_agent}

  test "only administrators can manage house ads and suspend campaigns" do
    assert {:error, :forbidden} = ManagePromotions.house_ads(@user)
    assert {:error, :forbidden} = ManagePromotions.create_house_ad(@user, %{})
    assert {:error, :forbidden} = ManagePromotions.set_suspended(@user, 1, true)
    assert {:error, :forbidden} = ManagePromotions.set_suspended(@agent, 1, true)
  end

  test "administrators can create and edit house promotions" do
    attrs = %{
      "title" => "Explore support",
      "path" => "/support",
      "surface" => "home",
      "position" => "4",
      "active" => "true"
    }

    assert :ok = ManagePromotions.create_house_ad(@admin, attrs)
    ad = Repo.get_by!(HouseAdRecord, title: "Explore support")

    assert :ok =
             ManagePromotions.update_house_ad(@admin, ad.id, Map.put(attrs, "active", "false"))

    refute Repo.get!(HouseAdRecord, ad.id).active
    assert {:error, :not_found} = ManagePromotions.update_house_ad(@admin, 999_999, attrs)
  end

  test "oversized campaign and target IDs are rejected before lookup" do
    sandbox = Repo.insert!(%SandboxRecord{name: "Example", slug: "ad-ids", published: true})

    Repo.get!(FeatureFlagRecord, "advertising_jobs")
    |> Ecto.Changeset.change(enabled: true, starts_at: nil, trial_until: nil)
    |> Repo.update!()

    id = "99999999999999999999"
    assert {:error, :invalid_target} = Promotions.create(sandbox.slug, @admin, "job", id)
    assert {:error, :invalid_target} = Promotions.pause(sandbox.slug, @admin, id)
  end

  test "suspension survives owner pause and reactivation" do
    owner = Repo.insert!(%UserRecord{username: "sandbox-owner", password_hash: "test"})
    sandbox = Repo.insert!(%SandboxRecord{name: "Example", slug: "ad-example", published: true})

    Repo.insert!(%OwnerRecord{
      sandbox_id: sandbox.id,
      user_id: owner.id,
      assigned_at: DateTime.utc_now(:second),
      active: true
    })

    campaign =
      Repo.insert!(%AdCampaignRecord{
        sandbox_id: sandbox.id,
        advertiser_id: owner.id,
        target_type: "sandbox",
        target_id: sandbox.id,
        active: true
      })

    assert [%{title: "Example", advertiser_id: owner_id}] =
             EctoCampaignRepository.featured("sandbox", 10)

    assert owner_id == owner.id
    assert [%{entry: %{name: "Example"}}] = EctoCampaignRepository.featured_sandboxes(10)
    assert :ok = ManagePromotions.set_suspended(@admin, campaign.id, true)
    assert EctoCampaignRepository.featured("sandbox", 10) == []
    assert EctoCampaignRepository.featured_sandboxes(10) == []
    assert :ok = EctoCampaignRepository.pause(sandbox.id, campaign.id)

    assert {:ok, _id} =
             EctoCampaignRepository.create(sandbox.id, owner.id, "sandbox", sandbox.id)

    assert EctoCampaignRepository.featured("sandbox", 10) == []
    assert :ok = ManagePromotions.set_suspended(@admin, campaign.id, false)
    assert [%{title: "Example"}] = EctoCampaignRepository.featured("sandbox", 10)
  end

  test "job and update campaigns are hidden while suspended" do
    owner = Repo.insert!(%UserRecord{username: "ad-owner", password_hash: "test"})
    sandbox = Repo.insert!(%SandboxRecord{name: "Example", slug: "ad-targets", published: true})

    Repo.insert!(%OwnerRecord{
      sandbox_id: sandbox.id,
      user_id: owner.id,
      assigned_at: DateTime.utc_now(:second),
      active: true
    })

    job =
      Repo.insert!(%JobRecord{
        sandbox_id: sandbox.id,
        author_id: owner.id,
        position_type: "moderator",
        title: "Moderator",
        description: "Help",
        requirements: "Experience",
        application_method: ""
      })

    update =
      Repo.insert!(%UpdateRecord{
        sandbox_id: sandbox.id,
        author_id: owner.id,
        title: "News",
        content: "Update",
        status: "published"
      })

    for {type, target, title} <- [{"job", job, "Moderator"}, {"update", update, "News"}] do
      campaign =
        Repo.insert!(%AdCampaignRecord{
          sandbox_id: sandbox.id,
          advertiser_id: owner.id,
          target_type: type,
          target_id: target.id,
          active: true
        })

      assert [%{title: ^title}] = EctoCampaignRepository.featured(type, 10)
      assert :ok = ManagePromotions.set_suspended(@admin, campaign.id, true)
      assert EctoCampaignRepository.featured(type, 10) == []
      assert :ok = ManagePromotions.set_suspended(@admin, campaign.id, false)
      assert [%{title: ^title}] = EctoCampaignRepository.featured(type, 10)
    end

    assert {:ok, campaigns} = ManagePromotions.campaigns(@admin, 1)
    assert Enum.any?(campaigns, &(&1.target_title == "Moderator"))
    assert Enum.any?(campaigns, &(&1.target_title == "News"))
  end

  test "funded campaigns are selected before the featured slot limit" do
    funded_owner =
      Repo.insert!(%UserRecord{username: "funded-advertiser", password_hash: "test"})

    funded_sandbox =
      Repo.insert!(%SandboxRecord{name: "Funded", slug: "funded-ad", published: true})

    funded_campaign =
      Repo.insert!(%AdCampaignRecord{
        sandbox_id: funded_sandbox.id,
        advertiser_id: funded_owner.id,
        target_type: "sandbox",
        target_id: funded_sandbox.id,
        active: true
      })

    Repo.update!(
      Ecto.Changeset.change(funded_campaign,
        inserted_at: DateTime.add(DateTime.utc_now(:second), -60, :second)
      )
    )

    Repo.insert!(%AdvertiserWalletRecord{
      user_id: funded_owner.id,
      balance_microunits: 10_000
    })

    for index <- 1..4 do
      owner =
        Repo.insert!(%UserRecord{
          username: "empty-advertiser-#{index}",
          password_hash: "test"
        })

      sandbox =
        Repo.insert!(%SandboxRecord{
          name: "Unfunded #{index}",
          slug: "unfunded-ad-#{index}",
          published: true
        })

      Repo.insert!(%AdCampaignRecord{
        sandbox_id: sandbox.id,
        advertiser_id: owner.id,
        target_type: "sandbox",
        target_id: sandbox.id,
        active: true
      })
    end

    assert [%{campaign_id: campaign_id}] =
             EctoCampaignRepository.featured("sandbox", 4, 10_000)

    assert campaign_id == funded_campaign.id
  end

  test "paid campaigns need enough balance for a click" do
    set_feature("advertising_sandboxes", enabled: true, starts_at: nil, trial_until: nil)
    set_feature("advertising_billing", enabled: true)

    previous_stripe = Application.get_env(:open_sbc, :stripe)
    Application.put_env(:open_sbc, :stripe, secret_key: "sk_test", webhook_secret: "whsec_test")

    on_exit(fn ->
      if previous_stripe,
        do: Application.put_env(:open_sbc, :stripe, previous_stripe),
        else: Application.delete_env(:open_sbc, :stripe)
    end)

    advertiser = Repo.insert!(%UserRecord{username: "low-balance", password_hash: "test"})

    sandbox =
      Repo.insert!(%SandboxRecord{
        name: "Low balance",
        slug: "low-balance",
        published: true
      })

    campaign =
      Repo.insert!(%AdCampaignRecord{
        sandbox_id: sandbox.id,
        advertiser_id: advertiser.id,
        target_type: "sandbox",
        target_id: sandbox.id,
        active: true
      })

    wallet =
      Repo.insert!(%AdvertiserWalletRecord{
        user_id: advertiser.id,
        balance_microunits: 9_999
      })

    assert Promotions.featured("sandbox") == []

    wallet
    |> Ecto.Changeset.change(balance_microunits: 10_000)
    |> Repo.update!()

    assert [%{campaign_id: campaign_id}] = Promotions.featured("sandbox")
    assert campaign_id == campaign.id
  end

  test "advertisers can pause their campaign after losing sandbox ownership" do
    former_owner = Repo.insert!(%UserRecord{username: "former-owner", password_hash: "test"})
    sandbox = Repo.insert!(%SandboxRecord{name: "Transferred", slug: "transferred-ad"})

    Repo.insert!(%OwnerRecord{
      sandbox_id: sandbox.id,
      user_id: former_owner.id,
      assigned_at: DateTime.utc_now(:second),
      active: false
    })

    campaign =
      Repo.insert!(%AdCampaignRecord{
        sandbox_id: sandbox.id,
        advertiser_id: former_owner.id,
        target_type: "sandbox",
        target_id: sandbox.id,
        active: true
      })

    viewer = %Viewer{id: former_owner.id, username: former_owner.username, role: :user}

    assert {:ok, %{campaigns: [%{id: campaign_id}]}} =
             Promotions.manage(sandbox.slug, viewer)

    assert campaign_id == campaign.id
    assert :ok = Promotions.pause(sandbox.slug, viewer, Integer.to_string(campaign.id))
    refute Repo.get!(AdCampaignRecord, campaign.id).active
  end

  defp set_feature(key, attrs) do
    Repo.get!(FeatureFlagRecord, key)
    |> Ecto.Changeset.change(attrs)
    |> Repo.update!()
  end
end
