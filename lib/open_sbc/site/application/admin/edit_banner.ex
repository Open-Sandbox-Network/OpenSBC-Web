defmodule OpenSbc.Site.Application.Admin.EditBanner do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Application.Admin.AdminBannerRepository
  alias OpenSbc.Site.Domain.Admin.{BannerInput, Input}

  @spec call(Viewer.t() | nil, term(), map()) ::
          {:ok, pos_integer()}
          | {:error, :forbidden | :not_found | {:invalid, [{atom(), String.t()}]}}
  def call(viewer, id, params) when is_map(params) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, attrs} <- BannerInput.parse(params),
         :ok <- AdminBannerRepository.impl().update(id, attrs) do
      {:ok, id}
    end
  end
end
