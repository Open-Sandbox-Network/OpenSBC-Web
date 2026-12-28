defmodule OpenSbc.Advertising.Application.ManagePromotions do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Advertising.Application.{CampaignRepository, HouseAdRepository}
  alias OpenSbc.Advertising.Domain.HouseAdInput
  alias OpenSbc.Community.Domain.RecordId

  def house_ads(viewer) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      {:ok, HouseAdRepository.impl().list()}
    end
  end

  def create_house_ad(viewer, params) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, attrs} <- HouseAdInput.parse(params) do
      HouseAdRepository.impl().create(attrs)
    end
  end

  def update_house_ad(viewer, id, params) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- RecordId.parse(id),
         {:ok, attrs} <- HouseAdInput.parse(params) do
      HouseAdRepository.impl().update(id, attrs)
    end
  end

  def campaigns(viewer, page) when is_integer(page) and page > 0 do
    with :ok <- AccountPolicy.require_staff(viewer) do
      {:ok, CampaignRepository.impl().list_admin(page, 51)}
    end
  end

  def set_suspended(viewer, id, suspended) when is_boolean(suspended) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- RecordId.parse(id) do
      CampaignRepository.impl().set_suspended(id, suspended)
    end
  end
end
