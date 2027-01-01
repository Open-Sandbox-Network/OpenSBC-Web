defmodule OpenSbc.FeatureFlags.Domain.FeatureFlagSettingsTest do
  use ExUnit.Case, async: true

  alias OpenSbc.FeatureFlags.Domain.FeatureFlagSettings

  test "parses editable timestamps and enabled state" do
    assert {:ok, attrs} =
             FeatureFlagSettings.parse("ads_jobs", %{
               "enabled" => "true",
               "starts_at" => "2027-01-08T00:00:00Z",
               "trial_until" => "",
               "ends_at" => "",
               "required_at" => ""
             })

    assert attrs.key == "ads_jobs"
    assert attrs.enabled
    assert attrs.starts_at == ~U[2027-01-08 00:00:00Z]
    assert attrs.trial_until == nil
  end

  test "rejects malformed keys, timestamps, and dates before the start" do
    assert {:error, {:invalid, _}} =
             FeatureFlagSettings.parse("Ads Jobs", %{"enabled" => "true"})

    assert {:error, {:invalid, _}} =
             FeatureFlagSettings.parse("ads_jobs", %{
               "starts_at" => "not a timestamp",
               "enabled" => "true"
             })

    assert {:error, {:invalid, _}} =
             FeatureFlagSettings.parse("ads_jobs", %{
               "enabled" => "true",
               "starts_at" => "2027-01-08T00:00:00Z",
               "trial_until" => "2027-01-07T00:00:00Z"
             })
  end
end
