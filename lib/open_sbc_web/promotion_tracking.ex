defmodule OpenSbcWeb.PromotionTracking do
  @moduledoc false

  @salt "promotion-tracking"
  @max_age 3_600

  def token(campaign_id, event) when event in ["click", "view"] do
    Phoenix.Token.sign(OpenSbcWeb.Endpoint, @salt, "#{campaign_id}:#{event}")
  end

  def valid?(campaign_id, event, token) when event in ["click", "view"] and is_binary(token) do
    case Phoenix.Token.verify(OpenSbcWeb.Endpoint, @salt, token, max_age: @max_age) do
      {:ok, value} -> value == "#{campaign_id}:#{event}"
      {:error, _reason} -> false
    end
  end

  def valid?(_campaign_id, _event, _token), do: false
end
