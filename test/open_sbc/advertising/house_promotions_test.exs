defmodule OpenSbc.Advertising.HousePromotionsTest do
  use OpenSbc.DataCase, async: false

  alias OpenSbc.Advertising.Application.HousePromotions
  alias OpenSbc.Advertising.Infrastructure.HouseAdRecord
  alias OpenSbc.FeatureFlags.Infrastructure.FeatureFlagRecord

  test "house ads follow the scheduled window and appear on their intended surfaces" do
    assert HousePromotions.featured("home", ~U[2026-12-31 23:59:59Z]) == []
    assert length(HousePromotions.featured("home", ~U[2027-01-01 00:00:00Z])) == 3

    assert [%{title: "Find a role and apply online", path: "/jobs#open-roles"}] =
             HousePromotions.featured("jobs", ~U[2027-01-26 23:59:59Z])

    assert HousePromotions.featured("home", ~U[2027-01-27 00:00:00Z]) == []
    assert HousePromotions.featured("unknown", ~U[2027-01-01 00:00:00Z]) == []
  end

  test "flag changes and inactive ads are respected" do
    now = ~U[2027-01-01 00:00:00Z]
    ad = Repo.one!(from ad in HouseAdRecord, where: ad.surface == "jobs")
    ad |> Ecto.Changeset.change(active: false) |> Repo.update!()
    assert HousePromotions.featured("jobs", now) == []

    flag = Repo.get!(FeatureFlagRecord, "house_feature_ads")
    flag |> Ecto.Changeset.change(enabled: false) |> Repo.update!()
    assert HousePromotions.featured("home", now) == []
  end

  test "the house ad schedule can be changed without a code update" do
    flag = Repo.get!(FeatureFlagRecord, "house_feature_ads")
    flag |> Ecto.Changeset.change(ends_at: ~U[2027-02-01 00:00:00Z]) |> Repo.update!()

    assert HousePromotions.featured("home", ~U[2027-01-27 00:00:00Z]) != []
    assert HousePromotions.featured("home", ~U[2027-02-01 00:00:00Z]) == []
  end
end
