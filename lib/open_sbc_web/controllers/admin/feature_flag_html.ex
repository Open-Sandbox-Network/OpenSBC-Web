defmodule OpenSbcWeb.Admin.FeatureFlagHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AdminComponents

  embed_templates "feature_flag_html/*"

  def iso8601(nil), do: ""
  def iso8601(%DateTime{} = value), do: DateTime.to_iso8601(value)

  def effective_enabled?(%{state: state}), do: state in [:trial, :on, :required]
  def state_label(%{state: :required}), do: "Required"
  def state_label(%{state: :trial}), do: "Trial"
  def state_label(%{state: :on}), do: "On"
  def state_label(%{state: :scheduled}), do: "Scheduled"
  def state_label(%{state: :payment_required}), do: "Payment required"
  def state_label(_flag), do: "Off"
end
