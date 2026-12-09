defmodule OpenSbc.Accounts.Application.DeleteAccount do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{AccountRepository, CheckCurrentPassword, RecordAuthEvent}
  alias OpenSbc.Accounts.Domain.{Account, Viewer}

  @spec call(Viewer.t(), term(), RecordAuthEvent.client()) ::
          :ok
          | {:error, :forbidden | :rate_limited | :not_found | {:invalid, [{atom(), String.t()}]}}
  def call(%Viewer{} = viewer, password, client) do
    with :ok <- ensure_not_owner(Viewer.owner?(viewer)),
         {:ok, account} <- CheckCurrentPassword.call(viewer.id, password, :password),
         :ok <- ensure_not_owner(Account.owner?(account)) do
      RecordAuthEvent.call("account-deleted", :success, client,
        user_id: account.id,
        username: account.username
      )

      AccountRepository.impl().delete(account.id)
    end
  end

  defp ensure_not_owner(true), do: {:error, :forbidden}
  defp ensure_not_owner(false), do: :ok
end
