defmodule OpenSbc.Accounts.Application.Admin.FetchRestorableAccount do
  @moduledoc false

  alias OpenSbc.Accounts.Application.AccountRepository
  alias OpenSbc.Accounts.Domain.{Account, Viewer}
  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term()) ::
          {:ok, Account.t()} | {:error, :forbidden | :not_found}
  def call(viewer, id) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, account} <- AccountRepository.impl().get(id),
         :ok <- AccountPolicy.allow(AccountPolicy.can_restore_access?(viewer, account.role)) do
      {:ok, account}
    end
  end
end
