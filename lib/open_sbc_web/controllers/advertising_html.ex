defmodule OpenSbcWeb.AdvertisingHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  embed_templates "advertising_html/*"

  def target_label("sandbox"), do: "Sandbox"
  def target_label("job"), do: "Job"
  def target_label("update"), do: "Update"
  def feature_state(:scheduled), do: "Scheduled"
  def feature_state(:trial), do: "Free trial"
  def feature_state(:on), do: "Available"
  def feature_state(:required), do: "Required"
  def feature_state(:payment_required), do: "Payment required"
  def feature_state(_state), do: "Unavailable"

  def wallet_amount(microunits) when is_integer(microunits) do
    cents = div(microunits + 500, 1_000)

    "$#{div(cents, 100)}.#{cents |> rem(100) |> Integer.to_string() |> String.pad_leading(2, "0")}"
  end
end
