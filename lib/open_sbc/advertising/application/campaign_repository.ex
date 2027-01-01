defmodule OpenSbc.Advertising.Application.CampaignRepository do
  @moduledoc false

  @callback create(pos_integer(), pos_integer(), String.t(), pos_integer()) ::
              {:ok, pos_integer()} | {:error, :invalid_target | :already_promoted}
  @callback pause(pos_integer(), pos_integer()) :: :ok | {:error, :not_found}
  @callback pause_for_advertiser(pos_integer(), pos_integer()) :: :ok | {:error, :not_found}
  @callback list_for_sandbox(pos_integer()) :: [map()]
  @callback list_for_advertiser(String.t(), pos_integer()) ::
              {:ok, map(), [map()]} | {:error, :not_found}
  @callback targets_for_sandbox(pos_integer()) :: [map()]
  @callback featured(String.t(), pos_integer(), non_neg_integer() | nil) :: [map()]
  @callback featured_sandboxes(pos_integer(), non_neg_integer() | nil) :: [map()]
  @callback destination(pos_integer()) :: {:ok, String.t()} | {:error, :not_found}
  @callback list_admin(pos_integer(), pos_integer()) :: [map()]
  @callback set_suspended(pos_integer(), boolean()) :: :ok | {:error, :not_found}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
