defmodule OpenSbc.Site.Application.Admin.ListBanners do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Application.Admin.AdminBannerRepository

  @limit 25

  @spec call(Viewer.t() | nil) :: {:ok, [AdminBannerRepository.row()]} | {:error, :forbidden}
  def call(viewer) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      {:ok, AdminBannerRepository.impl().recent(@limit)}
    end
  end
end
