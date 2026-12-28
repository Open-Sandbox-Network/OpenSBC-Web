defmodule OpenSbc.Accounts.Application.Admin.ChangeUserRole do
  @moduledoc false

  alias OpenSbc.Accounts.Application.Admin.AdminUserRepository
  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term(), term()) ::
          {:ok, %{username: String.t(), role: :user | :support_agent | :admin}}
          | {:error, :forbidden | :not_found | {:invalid, [{:role, String.t()}]}}
  def call(viewer, id, role) do
    repository = AdminUserRepository.impl()

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, role} <- AccountPolicy.assignable_role(role),
         {:ok, target} <- repository.target(id),
         :ok <- AccountPolicy.allow(AccountPolicy.can_change_role?(viewer, target.role)),
         :ok <- repository.update(id, %{role: Atom.to_string(role)}) do
      {:ok, %{username: target.username, role: role}}
    end
  end
end
