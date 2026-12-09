defmodule OpenSbc.Site.Application.Admin.TakeDownBanner do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Application.Admin.AdminBannerRepository
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term()) ::
          {:ok, pos_integer()} | {:error, :forbidden | :not_found}
  def call(viewer, id) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         :ok <- AdminBannerRepository.impl().deactivate(id) do
      {:ok, id}
    end
  end
end
