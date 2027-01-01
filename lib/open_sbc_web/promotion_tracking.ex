defmodule OpenSbcWeb.PromotionTracking do
  @moduledoc false

  @salt "promotion-tracking"
  @max_age 3_600

  def token(campaign_id, event, visitor)
      when event in ["click", "view"] and is_binary(visitor) do
    Phoenix.Token.sign(OpenSbcWeb.Endpoint, @salt, "#{campaign_id}:#{event}:#{visitor}")
  end

  def valid?(campaign_id, event, token, visitor)
      when event in ["click", "view"] and is_binary(token) and is_binary(visitor) do
    case Phoenix.Token.verify(OpenSbcWeb.Endpoint, @salt, token, max_age: @max_age) do
      {:ok, value} -> value == "#{campaign_id}:#{event}:#{visitor}"
      {:error, _reason} -> false
    end
  end

  def valid?(_campaign_id, _event, _token, _visitor), do: false
end
