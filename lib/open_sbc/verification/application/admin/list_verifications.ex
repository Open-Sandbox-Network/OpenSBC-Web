defmodule OpenSbc.Verification.Application.Admin.ListVerifications do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Verification.Application.Admin.AdminVerificationRepository
  alias OpenSbc.Verification.Domain.Admin.VerificationBadge

  @spec call(Viewer.t() | nil) :: {:ok, [map()]} | {:error, :forbidden}
  def call(viewer) do
    with :ok <- AccountPolicy.require_staff(viewer) do
      rows =
        Enum.map(AdminVerificationRepository.impl().list(), fn row ->
          Map.put(row, :badge, VerificationBadge.shown?(row.status, row.domain, row.website_url))
        end)

      {:ok, rows}
    end
  end
end
