defmodule OpenSbc.Accounts.Application.ShowSecuritySettings do
  @moduledoc false

  alias OpenSbc.Accounts.Application.{
    AccountRepository,
    AccountTokenStore,
    PasskeyRepository,
    TwoFactorRepository
  }

  alias OpenSbc.Accounts.Domain.{Account, Passkey, SecurityOverview, TotpSetting, Viewer}

  @spec call(Viewer.t()) :: {:ok, SecurityOverview.t()} | {:error, :not_found}
  def call(%Viewer{} = viewer) do
    with {:ok, account} <- AccountRepository.impl().get(viewer.id) do
      {two_factor, codes_left} = two_factor_state(account.id)

      {:ok,
       %SecurityOverview{
         email: account.email,
         email_verified: Account.email_verified?(account),
         pending_email: AccountTokenStore.impl().pending_email(account.id),
         two_factor: two_factor,
         recovery_codes_left: codes_left,
         passkeys: PasskeyRepository.impl().list(account.id),
         passkey_limit: Passkey.max_per_user(),
         can_delete: not Account.owner?(account)
       }}
    end
  end

  defp two_factor_state(user_id) do
    case TwoFactorRepository.impl().fetch_totp(user_id) do
      {:ok, %TotpSetting{confirmed: true}} ->
        {:on, TwoFactorRepository.impl().count_recovery_codes(user_id)}

      {:ok, %TotpSetting{}} ->
        {:pending, 0}

      {:error, :not_found} ->
        {:off, 0}
    end
  end
end
