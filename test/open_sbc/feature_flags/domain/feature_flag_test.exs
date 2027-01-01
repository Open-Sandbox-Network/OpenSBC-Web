defmodule OpenSbc.FeatureFlags.Domain.FeatureFlagTest do
  use ExUnit.Case, async: true

  alias OpenSbc.FeatureFlags.Domain.FeatureFlag

  @starts_at ~U[2027-01-01 00:00:00Z]
  @trial_until ~U[2027-01-22 00:00:00Z]
  @required_at ~U[2027-01-22 00:00:00Z]

  defp flag(overrides \\ %{}) do
    Map.merge(
      %{
        key: "sample",
        enabled: true,
        starts_at: @starts_at,
        ends_at: nil,
        trial_until: @trial_until,
        required_at: nil
      },
      overrides
    )
  end

  test "evaluates a staged feature and exact transition boundaries" do
    assert FeatureFlag.evaluate(flag(), ~U[2026-12-31 23:59:59Z]).state == :scheduled
    assert FeatureFlag.evaluate(flag(), @starts_at).state == :trial
    assert FeatureFlag.evaluate(flag(), ~U[2027-01-21 23:59:59Z]).state == :trial
    assert FeatureFlag.evaluate(flag(), @trial_until).state == :payment_required
  end

  test "required state takes effect at its exact boundary" do
    required = flag(%{trial_until: nil, required_at: @required_at})

    assert FeatureFlag.evaluate(required, ~U[2027-01-21 23:59:59Z]).state == :on
    assert FeatureFlag.evaluate(required, @required_at).state == :required
  end

  test "disabled and ended flags stay off" do
    assert FeatureFlag.evaluate(flag(%{enabled: false}), @starts_at).state == :off
    assert FeatureFlag.evaluate(flag(%{ends_at: @starts_at}), @starts_at).state == :off
    assert FeatureFlag.disabled("missing").state == :off
  end

  test "a required feature cannot be switched off after its required date" do
    required = flag(%{enabled: false, trial_until: nil, required_at: @required_at})

    assert FeatureFlag.evaluate(required, @required_at).state == :required
  end
end
