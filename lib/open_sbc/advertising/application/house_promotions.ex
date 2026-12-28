defmodule OpenSbc.Advertising.Application.HousePromotions do
  @moduledoc false

  alias OpenSbc.Advertising.Application.HouseAdRepository
  alias OpenSbc.FeatureFlags.Application.FeatureFlags

  @limit 4
  @feature_key "house_feature_ads"

  def featured(surface, now \\ DateTime.utc_now(:second)) do
    if FeatureFlags.enabled?(@feature_key, now) do
      HouseAdRepository.impl().featured(surface, @limit)
    else
      []
    end
  end
end
