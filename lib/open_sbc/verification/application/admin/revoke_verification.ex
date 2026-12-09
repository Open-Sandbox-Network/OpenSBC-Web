defmodule OpenSbc.Verification.Application.Admin.RevokeVerification do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Domain.Admin.Input
  alias OpenSbc.Verification.Application.Admin.AdminVerificationRepository

  @spec call(Viewer.t() | nil, term()) :: {:ok, String.t()} | {:error, :forbidden | :not_found}
  def call(viewer, sandbox_id) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, sandbox_id} <- Input.id(sandbox_id) do
      AdminVerificationRepository.impl().revoke(sandbox_id, viewer.id, DateTime.utc_now(:second))
    end
  end
end
