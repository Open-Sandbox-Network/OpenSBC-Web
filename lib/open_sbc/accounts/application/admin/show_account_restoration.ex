defmodule OpenSbc.Accounts.Application.Admin.ShowAccountRestoration do
  @moduledoc false

  alias OpenSbc.Accounts.Application.Admin.FetchRestorableAccount
  alias OpenSbc.Accounts.Application.{PasskeyRepository, TwoFactorRepository}
  alias OpenSbc.Accounts.Domain.{Account, TotpSetting, Viewer}

  @type restoration :: %{
          id: pos_integer(),
          username: String.t(),
          email: String.t() | nil,
          email_confirmed: boolean(),
          two_factor: boolean(),
          passkey_count: non_neg_integer()
        }

  @spec call(Viewer.t() | nil, term()) ::
          {:ok, restoration()} | {:error, :forbidden | :not_found}
  def call(viewer, id) do
    with {:ok, account} <- FetchRestorableAccount.call(viewer, id) do
      {:ok,
       %{
         id: account.id,
         username: account.username,
         email: account.email,
         email_confirmed: Account.email_verified?(account),
         two_factor: two_factor?(account.id),
         passkey_count: length(PasskeyRepository.impl().list(account.id))
       }}
    end
  end

  defp two_factor?(user_id),
    do:
      match?({:ok, %TotpSetting{confirmed: true}}, TwoFactorRepository.impl().fetch_totp(user_id))
end
