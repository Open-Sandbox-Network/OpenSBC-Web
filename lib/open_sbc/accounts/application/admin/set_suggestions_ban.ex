defmodule OpenSbc.Accounts.Application.Admin.SetSuggestionsBan do
  @moduledoc false

  alias OpenSbc.Accounts.Application.Admin.AdminUserRepository
  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term(), boolean()) ::
          {:ok, %{username: String.t(), banned: boolean()}}
          | {:error, :forbidden | :not_found}
  def call(viewer, id, banned) when is_boolean(banned) do
    repository = AdminUserRepository.impl()

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, target} <- repository.target(id),
         :ok <- AccountPolicy.allow(AccountPolicy.can_edit_account?(viewer, id, target.role)),
         :ok <- repository.update(id, %{suggestions_banned: banned}) do
      {:ok, %{username: target.username, banned: banned}}
    end
  end
end
