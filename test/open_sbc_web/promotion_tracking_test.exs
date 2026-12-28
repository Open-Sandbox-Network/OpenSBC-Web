defmodule OpenSbcWeb.PromotionTrackingTest do
  use ExUnit.Case, async: true

  alias OpenSbcWeb.PromotionTracking

  test "tracking tokens are bound to the browser session" do
    token = PromotionTracking.token(42, "click", "visitor-one")

    assert PromotionTracking.valid?(42, "click", token, "visitor-one")
    refute PromotionTracking.valid?(42, "click", token, "visitor-two")
    refute PromotionTracking.valid?(43, "click", token, "visitor-one")
  end
end
