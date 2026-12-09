defmodule OpenSbc.Accounts.Application.Admin.PreviewUserDeletion do
  @moduledoc false

  alias OpenSbc.Accounts.Application.Admin.AdminUserRepository
  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term()) ::
          {:ok, %{user: AdminUserRepository.target(), summary: %{atom() => non_neg_integer()}}}
          | {:error, :forbidden | :not_found}
  def call(viewer, id) do
    repository = AdminUserRepository.impl()

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, target} <- repository.target(id),
         :ok <- AccountPolicy.allow(AccountPolicy.can_delete?(viewer, target.role)) do
      {:ok, %{user: target, summary: repository.removal_summary(id)}}
    end
  end
end
