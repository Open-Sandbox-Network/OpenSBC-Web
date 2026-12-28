defmodule OpenSbc.Accounts.Application.Admin.CreatePasswordLink do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{IssueLinkToken, RecordAuthEvent}
  alias OpenSbc.Accounts.Application.Admin.FetchRestorableAccount
  alias OpenSbc.Accounts.Domain.Viewer

  @lifetime_minutes 24 * 60

  @spec call(Viewer.t() | nil, term(), RecordAuthEvent.client(), (String.t() -> String.t())) ::
          {:ok, String.t()} | {:error, :forbidden | :not_found}
  def call(viewer, id, client, link_for) do
    with {:ok, account} <- FetchRestorableAccount.call(viewer, id) do
      token = IssueLinkToken.call(:password_reset, account.id, nil, @lifetime_minutes)

      RecordAuthEvent.call("admin-password-link", :success, client,
        reason: "by #{viewer.username}",
        user_id: account.id,
        username: account.username
      )

      {:ok, link_for.(token)}
    end
  end
end
