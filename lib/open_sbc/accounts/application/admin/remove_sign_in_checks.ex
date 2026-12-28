defmodule OpenSbc.Accounts.Application.Admin.RemoveSignInChecks do
  @moduledoc false

  alias OpenSbc.Accounts.Application.Admin.FetchRestorableAccount

  alias OpenSbc.Accounts.Application.{
    PasskeyRepository,
    RecordAuthEvent,
    SessionStore,
    TwoFactorRepository
  }

  alias OpenSbc.Accounts.Domain.Viewer

  @spec call(Viewer.t() | nil, term(), RecordAuthEvent.client()) ::
          {:ok, %{id: pos_integer(), username: String.t()}} | {:error, :forbidden | :not_found}
  def call(viewer, id, client) do
    with {:ok, account} <- FetchRestorableAccount.call(viewer, id) do
      TwoFactorRepository.impl().disable(account.id)
      PasskeyRepository.impl().remove_all(account.id)
      SessionStore.impl().delete_all_sessions(account.id)

      RecordAuthEvent.call("admin-sign-in-checks-removed", :success, client,
        reason: "by #{viewer.username}",
        user_id: account.id,
        username: account.username
      )

      {:ok, %{id: account.id, username: account.username}}
    end
  end
end
