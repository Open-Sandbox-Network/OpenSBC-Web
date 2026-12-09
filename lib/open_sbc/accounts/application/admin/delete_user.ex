defmodule OpenSbc.Accounts.Application.Admin.DeleteUser do
  @moduledoc false

  alias OpenSbc.Accounts.Application.Admin.AdminUserRepository
  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term()) ::
          {:ok, %{id: pos_integer(), username: String.t()}} | {:error, :forbidden | :not_found}
  def call(viewer, id) do
    repository = AdminUserRepository.impl()

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, target} <- repository.target(id),
         :ok <- AccountPolicy.allow(AccountPolicy.can_delete?(viewer, target.role)),
         :ok <- repository.delete(id) do
      {:ok, %{id: id, username: target.username}}
    end
  end
end
